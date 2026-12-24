import axios from 'axios';

const GEOCODE_V4_BASE = 'https://geocode.googleapis.com/v4/geocode/address';
const PLACES_BASE = 'https://places.googleapis.com/v1/places:searchText';

export interface GeocodeResult {
  name: string;
  lat: number;
  lng: number;
  formattedAddress: string;
  placeId: string;
}

/**
 * 1) Try Geocoding API v4
 * 2) Fallback: Places API (New) Text Search (Demo key එකට විශ්වාසදායකයි)
 */
export async function geocode(query: string): Promise<GeocodeResult | null> {
  const apiKey =
    process.env.GOOGLE_GEOCODING_API_KEY || process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) throw new Error('GOOGLE_GEOCODING_API_KEY not set');

  // --- 1) Geocoding v4 ---
  try {
    const { data } = await axios.post(
      GEOCODE_V4_BASE,
      { address: query },
      {
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask':
            'results.formattedAddress,results.location,results.placeId',
        },
        timeout: 8000,
      }
    );

    const first = data?.results?.[0];
    if (first?.location) {
      return {
        name: query,
        lat: first.location.latitude,
        lng: first.location.longitude,
        formattedAddress: first.formattedAddress || query,
        placeId: first.placeId || '',
      };
    }
  } catch (err: any) {
    const status = err.response?.status;
    const msg = err.response?.data?.error?.message || err.message;
    console.warn(`[geocode v4] failed (${status}): ${msg} — trying Places fallback`);
  }

  // --- 2) Fallback: Places API (New) searchText ---
  try {
    const placesKey =
      process.env.GOOGLE_PLACES_API_KEY || process.env.GOOGLE_MAPS_API_KEY;
    const { data } = await axios.post(
      PLACES_BASE,
      { textQuery: query, pageSize: 1 },
      {
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': placesKey,
          'X-Goog-FieldMask':
            'places.id,places.displayName,places.location,places.formattedAddress',
        },
        timeout: 10000,
      }
    );

    const first = data?.places?.[0];
    if (first?.location?.latitude != null) {
      return {
        name: first.displayName?.text || query,
        lat: first.location.latitude,
        lng: first.location.longitude,
        formattedAddress: first.formattedAddress || query,
        placeId: first.id || '',
      };
    }
  } catch (err: any) {
    const status = err.response?.status;
    const msg = err.response?.data?.error?.message || err.message;
    console.error(`[geocode places fallback] failed (${status}): ${msg}`);
  }

  return null;
}