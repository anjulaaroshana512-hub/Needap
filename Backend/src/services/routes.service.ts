import axios from 'axios';

const ROUTES_BASE = 'https://routes.googleapis.com/directions/v2:computeRoutes';

export interface Coord {
  lat: number;
  lng: number;
}

export interface RouteResult {
  distanceMeters: number;
  duration: string;
  staticDuration?: string;
  encodedPolyline?: string;
  routeLabels?: string[];
  optimizedOrder?: number[];
  legs: RouteLeg[];
}

export interface RouteLeg {
  distanceMeters: number;
  durationSeconds: number;
}

export type Objective = 'fastest' | 'shortest';

/** A shorter route is only "practical" if it is not much slower than the fastest. */
const MAX_SHORTER_SLOWDOWN = 1.35;

export function parseSecs(d?: string): number {
  return d ? parseInt(d.replace('s', ''), 10) || 0 : 0;
}

/** Splits one Routes API response into the fastest and the practical shortest route. */
export function selectRoutes(routes: RouteResult[]): Record<Objective, RouteResult> {
  const fastest =
    routes.find((r) => r.routeLabels?.includes('DEFAULT_ROUTE')) ?? routes[0];
  const shorter = routes.find((r) => r.routeLabels?.includes('SHORTER_DISTANCE'));
  const practical =
    shorter &&
    shorter.distanceMeters < fastest.distanceMeters &&
    parseSecs(shorter.duration) <= parseSecs(fastest.duration) * MAX_SHORTER_SLOWDOWN;
  return { fastest, shortest: practical ? shorter : fastest };
}

const MODE_TO_GOOGLE: Record<string, string> = {
  Car: 'DRIVE',
  Van: 'DRIVE',
  Bike: 'TWO_WHEELER',
  Walk: 'WALK',
  'Three-Wheeler': 'DRIVE',
};

const FIELD_MASK = [
  'routes.distanceMeters',
  'routes.duration',
  'routes.staticDuration',
  'routes.routeLabels',
  'routes.polyline.encodedPolyline',
  'routes.optimizedIntermediateWaypointIndex',
  'routes.legs.distanceMeters',
  'routes.legs.duration',
].join(',');

export function modeToGoogle(mode: string): string {
  return MODE_TO_GOOGLE[mode] || 'DRIVE';
}

export async function computeRoutes(params: {
  origin: Coord;
  destination: Coord;
  intermediates?: Coord[];
  travelMode: string;
  departureTime?: string;
  /** Vehicle direction at the origin (DRIVE / TWO_WHEELER only). */
  heading?: number;
  /** Also request Google's shorter-distance reference route. */
  includeShorter?: boolean;
}): Promise<Record<Objective, RouteResult>> {
  const apiKey =
    process.env.GOOGLE_ROUTES_API_KEY || process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) throw new Error('GOOGLE_ROUTES_API_KEY not set');

  const googleMode = modeToGoogle(params.travelMode);
  const intermediates = params.intermediates || [];

  const body: Record<string, any> = {
    origin: {
      location: {
        latLng: { latitude: params.origin.lat, longitude: params.origin.lng },
      },
    },
    destination: {
      location: {
        latLng: {
          latitude: params.destination.lat,
          longitude: params.destination.lng,
        },
      },
    },
    travelMode: googleMode,
    computeAlternativeRoutes: false,
    // Detailed geometry, so off-route checks don't misfire on bends.
    polylineQuality: 'HIGH_QUALITY',
  };

  const motorised = googleMode === 'DRIVE' || googleMode === 'TWO_WHEELER';
  if (motorised && params.heading != null) {
    body.origin.location.heading = Math.round(params.heading) % 360;
  }

  if (intermediates.length > 0) {
    body.intermediates = intermediates.map((c) => ({
      location: { latLng: { latitude: c.lat, longitude: c.lng } },
    }));
  }

  // WALK වලට routingPreference දාන්න බැහැ
  if (motorised) {
    body.routingPreference = 'TRAFFIC_AWARE';
    if (params.includeShorter) body.requestedReferenceRoutes = ['SHORTER_DISTANCE'];
  }

  if (params.departureTime) body.departureTime = params.departureTime;

  if (params.travelMode === 'Bike' || params.travelMode === 'Three-Wheeler') {
    body.routeModifiers = { avoidHighways: true };
  }

  const post = () =>
    axios.post(ROUTES_BASE, body, {
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        'X-Goog-FieldMask': FIELD_MASK,
      },
      timeout: 15000,
    });

  let response;
  try {
    response = await post();
  } catch (err: any) {
    // Shorter-distance routes are pre-GA: fall back to the normal route.
    if (err.response?.status !== 400 || !body.requestedReferenceRoutes) throw err;
    delete body.requestedReferenceRoutes;
    response = await post();
  }

  const routes: any[] = response.data?.routes ?? [];
  if (!routes.length) throw new Error('No route returned from Google Routes API');

  return selectRoutes(routes.map((route) => ({
    distanceMeters: route.distanceMeters || 0,
    duration: route.duration || '0s',
    staticDuration: route.staticDuration,
    encodedPolyline: route.polyline?.encodedPolyline,
    routeLabels: route.routeLabels,
    optimizedOrder: route.optimizedIntermediateWaypointIndex,
    legs: (route.legs ?? []).map((l: any) => ({
      distanceMeters: l.distanceMeters || 0,
      durationSeconds: parseSecs(l.duration),
    })),
  })));
}