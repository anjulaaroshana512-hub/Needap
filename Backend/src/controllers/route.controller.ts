import { Request, Response } from 'express';
import mongoose from 'mongoose';
import { RouteService } from '../services/route.service.js';
import Route from '../models/Route.js';

const VALID_MODES = ['Car', 'Bike', 'Walk', 'Van', 'Three-Wheeler'] as const;

export const saveAndOptimizeRoute = async (req: Request, res: Response): Promise<void> => {
  try {
    const { 
      userId, 
      selectedStops, 
      travelMode, 
      initialDestination, 
      origin,
      minRating = 0,
      openNowOnly = true 
    } = req.body;

    // Validate stops
    if (!Array.isArray(selectedStops) || selectedStops.length === 0) {
      res.status(400).json({ success: false, message: 'Please select at least one stop.' });
      return;
    }

    // Validate travel mode
    if (!travelMode || !VALID_MODES.includes(travelMode)) {
      res.status(400).json({
        success: false,
        message: `travelMode must be one of: ${VALID_MODES.join(', ')}`,
      });
      return;
    }

    // Validate origin (කලින් frontend එකෙන් origin එව්වේ නැත්නම් default වශයෙන් Colombo ගන්නවා)
    const validOrigin = origin && origin.lat && origin.lng ? origin : { lat: 6.9271, lng: 79.8612 };

    // Google API එකට අලුත් request format එකට යවනවා
    const optimizationResult = await RouteService.calculateOptimizedRoutes({
      userId,
      origin: validOrigin,
      selectedStops,
      destination: initialDestination || undefined,
      travelMode,
      minRating,
      openNowOnly,
    });

    // Save to DB (best-effort)
    let savedRouteId: unknown = null;
    if (mongoose.connection.readyState === 1) {
      try {
        // route එකේ පළවෙනි එක (Time-Optimized) DB එකේ save කරනවා
        const bestRoute = optimizationResult.routes.find((r: any) => r.isBestValue) || optimizationResult.routes[0];
        const orderedStopsNames = bestRoute.waypoints.map((w: any) => w.name);

        const savedRoute = await new Route({
          userId: userId || undefined,
          selectedStops,
          orderedStops: orderedStopsNames,
          travelMode,
          optimizedPath: bestRoute,
          alternatives: optimizationResult.routes.filter((r: any) => !r.isBestValue),
        }).save();
        savedRouteId = savedRoute._id;
      } catch (dbError) {
        console.error('Could not save route:', dbError);
      }
    }

    res.status(201).json({
      success: true,
      message: optimizationResult.message,
      data: {
        savedRouteId,
        availableRoutes: optimizationResult.routes,
        warnings: optimizationResult.warnings,
        unresolvedStops: optimizationResult.unresolvedStops,
      },
    });
  } catch (error) {
    const msg = error instanceof Error ? error.message : 'Internal Server Error';
    console.error('Error optimizing route:', error);
    res.status(500).json({ success: false, message: msg });
  }
};

export const getRouteHistory = async (req: Request, res: Response): Promise<void> => {
  try {
    const { userId } = req.params;
    const routes = await Route.find({ userId })
      .sort({ createdAt: -1 })
      .limit(20)
      .lean();
    res.json({ success: true, count: routes.length, data: routes });
  } catch (err) {
    res.status(500).json({ success: false, message: 'Internal Server Error' });
  }
};

export const deleteRoute = async (req: Request, res: Response): Promise<void> => {
  try {
    const { id } = req.params;
    await Route.findByIdAndDelete(id);
    res.json({ success: true, message: 'Route deleted.' });
  } catch {
    res.status(500).json({ success: false, message: 'Internal Server Error' });
  }
};