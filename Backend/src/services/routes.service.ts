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
].join(',');

export function modeToGoogle(mode: string): string {
  return MODE_TO_GOOGLE[mode] || 'DRIVE';
}

export async function computeRoute(params: {
  origin: Coord;
  destination: Coord;
  intermediates?: Coord[];
  travelMode: string;
  routingPreference?: 'TRAFFIC_AWARE' | 'TRAFFIC_UNAWARE';
  optimizeWaypointOrder?: boolean;
  departureTime?: string;
}): Promise<RouteResult> {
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
  };

  if (intermediates.length > 0) {
    body.intermediates = intermediates.map((c) => ({
      location: { latLng: { latitude: c.lat, longitude: c.lng } },
    }));
  }

  // WALK වලට routingPreference දාන්න බැහැ
  if (googleMode === 'DRIVE' || googleMode === 'TWO_WHEELER') {
    body.routingPreference = params.routingPreference || 'TRAFFIC_AWARE';
  }

  if (params.optimizeWaypointOrder && intermediates.length > 0) {
    body.optimizeWaypointOrder = true;
  }

  if (params.departureTime) body.departureTime = params.departureTime;

  if (params.travelMode === 'Bike' || params.travelMode === 'Three-Wheeler') {
    body.routeModifiers = { avoidHighways: true };
  }

  const response = await axios.post(ROUTES_BASE, body, {
    headers: {
      'Content-Type': 'application/json',
      'X-Goog-Api-Key': apiKey,
      'X-Goog-FieldMask': FIELD_MASK,
    },
    timeout: 30000,
  });

  const route = response.data?.routes?.[0];
  if (!route) throw new Error('No route returned from Google Routes API');

  return {
    distanceMeters: route.distanceMeters || 0,
    duration: route.duration || '0s',
    staticDuration: route.staticDuration,
    encodedPolyline: route.polyline?.encodedPolyline,
    routeLabels: route.routeLabels,
    optimizedOrder: route.optimizedIntermediateWaypointIndex,
  };
}