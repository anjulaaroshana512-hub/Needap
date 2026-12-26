import { Request, Response } from 'express';
import { searchPlacesByDistance } from '../services/places.service.js';

export const getNearbyPlaces = async (req: Request, res: Response): Promise<void> => {
  try {
    const q = req.query;
    const latitude = Number(q.lat);
    const longitude = Number(q.lng);
    const maxDist = Math.min(Math.max(Number(q.radius ?? 10000), 100), 50000);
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

    const places = await searchPlacesByDistance(latitude, longitude, subcategory, maxDist);
    res.json({ success: true, count: places.length, data: places });
  } catch (err: any) {
    console.error('getNearbyPlaces error:', err.response?.data?.error?.message ?? err.message);
    res.status(502).json({ success: false, message: 'Could not search nearby places.' });
  }
};