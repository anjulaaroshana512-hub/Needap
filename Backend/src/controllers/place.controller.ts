import { Request, Response } from 'express';
import { findNearbyPlaces, PlaceResult } from '../services/places.service.js';

export const getNearbyPlaces = async (req: Request, res: Response): Promise<void> => {
  try {
    const q = req.query;
    const latitude = Number(q.lat);
    const longitude = Number(q.lng);
    const maxDist = Math.min(Math.max(Number(q.radius ?? 3000), 100), 50000);
    const minRating = Number(q.minRating ?? 0);
    const subcategory = typeof q.subcategory === 'string' ? q.subcategory : undefined;

    if (
      !Number.isFinite(latitude) ||
      !Number.isFinite(longitude) ||
      Math.abs(latitude) > 90 ||
      Math.abs(longitude) > 180
    ) {
      res.status(400).json({
        success: false,
        message: 'lat and lng are required and must be valid coordinates.',
      });
      return;
    }

    if (!subcategory) {
      res.status(400).json({
        success: false,
        message: 'subcategory is required.',
      });
      return;
    }

    // ✅ දැන් අපි Google Places API එක use කරනවා
    const places = await findNearbyPlaces(
      latitude,
      longitude,
      maxDist,
      subcategory,
      minRating,
      true // Default to openNow for nearby
    );

    // Frontend එකට ඕන format එකට හරවනවා
    const formattedPlaces = places.map((p) => ({
      osmId: p.placeId, // Frontend එකේ 'osmId' කියලා තියෙන නිසා ඒකට map කරනවා
      name: p.name,
      category: subcategory,
      subcategory: subcategory,
      lat: p.lat,
      lng: p.lng,
      distanceM: 0, // (Optional: distance එක මෙතනදී calculate කරන්න පුළුවන්)
      isOpen: p.openNow ?? true,
      rating: p.rating ?? 0,
      ratingCount: p.userRatingCount ?? 0,
    }));

    // Distance එක calculate කරලා sort කරමු
    function haversineMeters(lat1: number, lng1: number, lat2: number, lng2: number): number {
      const R = 6371008.8;
      const toRad = (deg: number) => (deg * Math.PI) / 180;
      const dLat = toRad(lat2 - lat1);
      const dLng = toRad(lng2 - lng1);
      const a = Math.sin(dLat / 2) ** 2 + Math.cos(toRad(lat1)) * Math.cos(toRad(lat2)) * Math.sin(dLng / 2) ** 2;
      return Math.round(2 * R * Math.asin(Math.min(1, Math.sqrt(a))));
    }

    formattedPlaces.forEach((p) => {
      p.distanceM = haversineMeters(latitude, longitude, p.lat, p.lng);
    });

    formattedPlaces.sort((a, b) => a.distanceM - b.distanceM);

    res.json({
      success: true,
      count: formattedPlaces.length,
      data: formattedPlaces,
    });
  } catch (err: any) {
    console.error('getNearbyPlaces error:', err);
    res.status(500).json({
      success: false,
      message: err.message || 'Internal Server Error',
    });
  }
};