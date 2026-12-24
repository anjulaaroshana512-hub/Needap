import { geocode } from './geocode.service.js';
import { findNearbyPlaces, PlaceResult } from './places.service.js';
import { Coord, computeRoute, modeToGoogle } from './routes.service.js';

export interface RouteRequestData {
  userId?: string;
  origin: Coord;
  selectedStops: string[];
  destination?: string | Coord;
  travelMode: string;
  departureTime?: string;
  minRating?: number;
  openNowOnly?: boolean;
}

interface ResolvedStop {
  needName: string;
  candidates: PlaceResult[];
}

interface ChosenPlace extends PlaceResult {
  category: string;
  order?: number;
  isFirstStop?: boolean;
}

function haversineMeters(a: Coord, b: Coord): number {
  const R = 6371008.8;
  const toRad = (deg: number) => (deg * Math.PI) / 180;
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const s =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(a.lat)) * Math.cos(toRad(b.lat)) * Math.sin(dLng / 2) ** 2;
  return Math.round(2 * R * Math.asin(Math.min(1, Math.sqrt(s))));
}

function parseSecs(d?: string): number {
  if (!d) return 0;
  return parseInt(d.replace('s', ''), 10) || 0;
}

function nearestNeighborOrder(
  origin: Coord,
  places: ChosenPlace[]
): ChosenPlace[] {
  const remaining = [...places];
  const ordered: ChosenPlace[] = [];
  let current: Coord = origin;

  while (remaining.length > 0) {
    let bestIdx = 0;
    let bestDist = Infinity;
    for (let i = 0; i < remaining.length; i++) {
      const p = remaining[i];
      const d = haversineMeters(current, { lat: p.lat, lng: p.lng });
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    const next = remaining.splice(bestIdx, 1)[0];
    ordered.push(next);
    current = { lat: next.lat, lng: next.lng };
  }
  return ordered;
}

export class RouteService {
  static async calculateOptimizedRoutes(data: RouteRequestData) {
    const startTime = Date.now();
    const {
      origin,
      selectedStops,
      destination,
      travelMode,
      departureTime,
      minRating = 0,
      openNowOnly = true,
    } = data;

    if (!selectedStops?.length) {
      throw new Error('Please select at least one stop.');
    }

    const warnings: string[] = [];
    const unresolvedStops: string[] = [];

    // 1. ✅ Geocode destination + Places lookups PARALLEL
    const destinationPromise = (async () => {
      let destinationCoord: Coord | null = null;
      let destinationName: string | null = null;
      let destinationAddress: string | null = null;

      if (typeof destination === 'string' && destination.trim()) {
        const geo = await geocode(destination);
        if (geo) {
          destinationCoord = { lat: geo.lat, lng: geo.lng };
          destinationName = destination;
          destinationAddress = geo.formattedAddress;
        } else {
          warnings.push(`Could not geocode destination: "${destination}"`);
        }
      } else if (destination && typeof destination === 'object') {
        destinationCoord = destination;
        destinationName = 'Destination';
      }
      return { destinationCoord, destinationName, destinationAddress };
    })();

    const stopsPromises = selectedStops.map(async (needName) => {
      const places = await findNearbyPlaces(
        origin.lat,
        origin.lng,
        10000,
        needName,
        minRating,
        openNowOnly
      );
      return { needName, places };
    });

    const [destResult, stopsResults] = await Promise.all([
      destinationPromise,
      Promise.all(stopsPromises),
    ]);

    const { destinationCoord, destinationName, destinationAddress } = destResult;
    console.log(`[route] Places+Geocode done in ${Date.now() - startTime}ms`);

    // 2. Collect resolved stops
    const resolvedStops: ResolvedStop[] = [];
    for (const { needName, places } of stopsResults) {
      if (places.length === 0) {
        unresolvedStops.push(needName);
        warnings.push(
          `No places found for "${needName}" (openNow=${openNowOnly}, minRating=${minRating})`
        );
      } else {
        resolvedStops.push({ needName, candidates: places });
      }
    }

    if (resolvedStops.length === 0) {
      throw new Error(
        'No stops could be resolved. Try widening the search or adjusting filters.'
      );
    }

    // 3. Top candidate per stop + category
    const rawChosen: ChosenPlace[] = resolvedStops.map((rs) => ({
      ...rs.candidates[0],
      category: rs.needName,
    }));

    // 4. Nearest neighbor order
    const nnOrdered = nearestNeighborOrder(origin, rawChosen);

    // 5. Destination / open-ended handling
    let finalDest: Coord;
    let finalDestPlace: ChosenPlace | null = null;
    let intermediatePlaces: ChosenPlace[];

    if (destinationCoord) {
      finalDest = destinationCoord;
      finalDestPlace = null;
      intermediatePlaces = nnOrdered;
    } else if (nnOrdered.length === 1) {
      const only = nnOrdered[0];
      finalDest = { lat: only.lat, lng: only.lng };
      finalDestPlace = only;
      intermediatePlaces = [];
    } else {
      const lastPlace = nnOrdered[nnOrdered.length - 1];
      finalDest = { lat: lastPlace.lat, lng: lastPlace.lng };
      finalDestPlace = lastPlace;
      intermediatePlaces = nnOrdered.slice(0, -1);
    }

    intermediatePlaces = intermediatePlaces.map((p, i) => ({
      ...p,
      order: i + 1,
      isFirstStop: i === 0,
    }));

    if (finalDestPlace) {
      finalDestPlace = {
        ...finalDestPlace,
        order: intermediatePlaces.length + 1,
        isFirstStop: intermediatePlaces.length === 0,
      };
    }

    const intermediateCoords: Coord[] = intermediatePlaces.map((p) => ({
      lat: p.lat,
      lng: p.lng,
    }));

    const googleMode = modeToGoogle(travelMode);
    const isDrive = googleMode === 'DRIVE' || googleMode === 'TWO_WHEELER';

    // 6. ✅ Route 1 + Route 2 PARALLEL
    const routeStart = Date.now();
    const [distanceRoute, timeRoute] = await Promise.all([
      computeRoute({
        origin,
        destination: finalDest,
        intermediates: intermediateCoords,
        travelMode,
        routingPreference: isDrive ? 'TRAFFIC_UNAWARE' : undefined,
        optimizeWaypointOrder: false,
        departureTime,
      }),
      computeRoute({
        origin,
        destination: finalDest,
        intermediates: intermediateCoords,
        travelMode,
        routingPreference: isDrive ? 'TRAFFIC_AWARE' : undefined,
        optimizeWaypointOrder: false,
        departureTime,
      }),
    ]);
    console.log(`[route] Routes API done in ${Date.now() - routeStart}ms`);
    console.log(`[route] TOTAL done in ${Date.now() - startTime}ms`);

    const buildRouteObj = (
      routeId: string,
      routeName: string,
      res: typeof timeRoute,
      orderedIntermediates: ChosenPlace[],
      isBestValue: boolean
    ) => {
      const durationSecs = parseSecs(res.duration);
      const staticSecs = parseSecs(res.staticDuration);
      const trafficDelayMins = res.staticDuration
        ? Math.max(0, Math.round((durationSecs - staticSecs) / 60))
        : null;

      const finalWaypoint = finalDestPlace
        ? {
            name: finalDestPlace.name,
            placeId: finalDestPlace.placeId,
            lat: finalDestPlace.lat,
            lng: finalDestPlace.lng,
            rating: finalDestPlace.rating ?? null,
            userRatingCount: finalDestPlace.userRatingCount ?? null,
            openNow: finalDestPlace.openNow ?? null,
            formattedAddress: finalDestPlace.formattedAddress ?? null,
            category: finalDestPlace.category ?? null,
            order: finalDestPlace.order ?? orderedIntermediates.length + 1,
            isFirstStop: finalDestPlace.isFirstStop ?? false,
          }
        : {
            name: destinationName || 'Destination',
            placeId: null,
            lat: finalDest.lat,
            lng: finalDest.lng,
            rating: null,
            userRatingCount: null,
            openNow: null,
            formattedAddress: destinationAddress,
            category: 'Destination',
            order: null,
            isFirstStop: false,
          };

      const waypoints = [
        ...orderedIntermediates.map((p, idx) => ({
          name: p.name,
          placeId: p.placeId,
          lat: p.lat,
          lng: p.lng,
          rating: p.rating ?? null,
          userRatingCount: p.userRatingCount ?? null,
          openNow: p.openNow ?? null,
          formattedAddress: p.formattedAddress ?? null,
          category: p.category ?? null,
          order: p.order ?? idx + 1,
          isFirstStop: p.isFirstStop ?? idx === 0,
        })),
        finalWaypoint,
      ];

      return {
        routeId,
        routeName,
        travelMode,
        waypoints,
        totalDistance: `${(res.distanceMeters / 1000).toFixed(1)} km`,
        estimatedDuration: `${Math.round(durationSecs / 60)} mins`,
        trafficDelay:
          trafficDelayMins != null ? `${trafficDelayMins} mins` : 'N/A',
        estimatedCost: 'N/A (Demo key: fuel API not available)',
        geometry: res.encodedPolyline || '',
        isBestValue,
      };
    };

    return {
      success: true,
      message:
        'Routes calculated via Google Routes (Compute Routes) & Places API (New)',
      routes: [
        buildRouteObj(
          'distance',
          'Shorter Route (Distance / No-Traffic)',
          distanceRoute,
          intermediatePlaces,
          false
        ),
        buildRouteObj(
          'time',
          'Time-Optimized Route (Traffic-Aware, Recommended)',
          timeRoute,
          intermediatePlaces,
          true
        ),
      ],
      warnings,
      unresolvedStops,
    };
  }
}