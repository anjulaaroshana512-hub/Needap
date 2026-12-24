import axios from 'axios';

const PLACES_BASE = 'https://places.googleapis.com/v1/places:searchText';

const CATEGORY_TO_GOOGLE_TYPE: Record<string, string> = {
  'ATM': 'atm',
  'Bank Branch': 'bank',
  'Currency Exchange': 'currency_exchange',
  'Supermarket': 'supermarket',
  'Mini Mart / Grocery': 'convenience_store',
  'Organic Produce Store': 'grocery_store',
  'Pharmacy / Medical Store': 'pharmacy',
  'Hospital / Medical Center': 'hospital',
  'Dental Clinic / Lab': 'dentist',
  'Clinic': 'doctor',
  'Doctors': 'doctor',
  'Restaurant / Dine-in': 'restaurant',
  'Café & Bakery': 'cafe',
  'Fast Food / Takeaway': 'meal_takeaway',
  'Bakery': 'bakery',
  'Fuel Station (Petrol/Diesel)': 'gas_station',
  'EV Charging Station': 'electric_vehicle_charging_station',
  'Car Wash & Detailing': 'car_wash',
  'Service & Repair Center': 'car_repair',
  'Tyre Shop & Puncture': 'car_repair',
  'Post Office': 'post_office',
  'Bookshop': 'book_store',
  'Printing & Stationery': 'book_store',
  'Tech Accessories': 'electronics_store',
  'Hair Salon / Barber': 'hair_salon',
  'Beauty Parlour / Spa': 'beauty_salon',
  'Cosmetics Store': 'store',
  'Hardware Store': 'hardware_store',
  'Electrical & Lighting': 'hardware_store',
  'Plumbing & Sanitary': 'hardware_store',
  'Clothing Boutique': 'clothing_store',
  'Footwear Store': 'shoe_store',
  'Tailor Shop': 'clothing_store',
  'Bus Station / Stand': 'bus_station',
  'Railway Station': 'train_station',
  'Taxi / Three-Wheeler Stand': 'taxi_stand',
  'Mobile Repair Shop': 'store',
  'Appliance Service': 'store',
  'Electronic Components': 'electronics_store',
  'Gym & Fitness Center': 'gym',
  'Sports Goods Store': 'store',
  'Swimming Pool': 'store',
  'Veterinary Clinic': 'veterinary_care',
  'Pet Food & Supplies': 'pet_store',
  'Pet Grooming': 'pet_store',
  'Laundromat': 'laundry',
  'Dry Cleaner': 'laundry',
  'Ironing Service': 'laundry',
  'Temple / Church / Mosque': 'church',
  'Religious Bookstore': 'book_store',
  'Hotel / Resort': 'hotel',
  'Guest House / Inn': 'lodging',
  'Plant Nursery': 'store',
  'Garden Center & Fertilizer': 'store',
  'Florist / Flower Shop': 'florist',
  'Gift & Souvenir Shop': 'store',
  'Toy Store': 'toy_store',
};

export const SUPPORTED_SUBCATEGORIES = Object.keys(CATEGORY_TO_GOOGLE_TYPE);

export interface PlaceResult {
  placeId: string;
  name: string;
  lat: number;
  lng: number;
  rating?: number;
  userRatingCount?: number;
  openNow?: boolean;
  formattedAddress?: string;
}

function bayesianRating(
  rating: number,
  count: number,
  priorCount = 20,
  globalMean = 3.5
): number {
  return (
    (count / (count + priorCount)) * rating +
    (priorCount / (count + priorCount)) * globalMean
  );
}

function haversineMeters(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const R = 6371008.8;
  const toRad = (d: number) => (d * Math.PI) / 180;
  const dLat = toRad(lat2 - lat1);
  const dLng = toRad(lng2 - lng1);
  const a =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
  return Math.round(2 * R * Math.asin(Math.min(1, Math.sqrt(a))));
}

export async function findNearbyPlaces(
  lat: number,
  lng: number,
  radiusMeters: number,
  subcategory: string,
  minRating = 0,
  openNowOnly = true
): Promise<PlaceResult[]> {
  const apiKey =
    process.env.GOOGLE_PLACES_API_KEY || process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) throw new Error('GOOGLE_PLACES_API_KEY not set');

  const googleType = CATEGORY_TO_GOOGLE_TYPE[subcategory];
  if (!googleType) {
    console.warn(`[places] Unknown subcategory: ${subcategory}`);
    return [];
  }

  const baseBody: Record<string, any> = {
    textQuery: subcategory,
    pageSize: 10,
    rankPreference: 'DISTANCE',
    locationBias: {
      circle: {
        center: { latitude: lat, longitude: lng },
        radius: Math.min(radiusMeters, 50000),
      },
    },
  };
  if (openNowOnly) baseBody.openNow = true;

  const fullMask =
    'places.id,places.displayName,places.location,places.formattedAddress,places.rating,places.userRatingCount,places.currentOpeningHours.openNow';
  const minimalMask =
    'places.id,places.displayName,places.location,places.formattedAddress,places.currentOpeningHours.openNow';

  // ✅ Max 2 attempts only (fast fail)
  const attempts: Array<{ body: Record<string, any>; mask: string }> = [
    { body: { ...baseBody, includedType: googleType }, mask: fullMask },
    { body: { ...baseBody }, mask: minimalMask },
  ];

  let data: any = null;
  for (const attempt of attempts) {
    try {
      const res = await axios.post(PLACES_BASE, attempt.body, {
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': apiKey,
          'X-Goog-FieldMask': attempt.mask,
        },
        timeout: 7000, // ⚡ 7s per attempt
      });
      data = res.data;
      break;
    } catch (err: any) {
      const status = err.response?.status;
      const msg = err.response?.data?.error?.message || err.message;
      console.warn(`[places] attempt failed (${status}): ${msg}`);
      // 429 (quota) නම් තව උත්සාහ කරන්න එපා
      if (status === 429) break;
    }
  }

  if (!data) return [];

  const places: PlaceResult[] = (data.places || [])
    .filter((p: any) => p.location?.latitude != null)
    .map((p: any) => ({
      placeId: p.id,
      name: p.displayName?.text || subcategory,
      lat: p.location.latitude,
      lng: p.location.longitude,
      rating: p.rating,
      userRatingCount: p.userRatingCount,
      openNow: p.currentOpeningHours?.openNow,
      formattedAddress: p.formattedAddress,
    }))
    .filter(
      (p: PlaceResult) =>
        haversineMeters(lat, lng, p.lat, p.lng) <=
        Math.min(radiusMeters, 50000)
    );

  const hasRatings = places.some((p) => typeof p.rating === 'number');

  let filtered = places;
  if (hasRatings && minRating > 0) {
    filtered = places.filter((p) => {
      if (p.rating == null) return false;
      return bayesianRating(p.rating, p.userRatingCount || 0) >= minRating;
    });
  }

  if (hasRatings) {
    filtered.sort((a, b) => {
      const ab =
        a.rating != null
          ? bayesianRating(a.rating, a.userRatingCount || 0)
          : -1;
      const bb =
        b.rating != null
          ? bayesianRating(b.rating, b.userRatingCount || 0)
          : -1;
      return bb - ab;
    });
  } else {
    filtered.sort(
      (a, b) =>
        haversineMeters(lat, lng, a.lat, a.lng) -
        haversineMeters(lat, lng, b.lat, b.lng)
    );
  }

  return filtered.slice(0, 3);
}