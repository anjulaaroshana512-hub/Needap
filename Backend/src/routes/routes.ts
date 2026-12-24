import { Router } from 'express';
import {
  saveAndOptimizeRoute,
  getRouteHistory,
  deleteRoute,
  reroute,
} from '../controllers/route.controller.js';
import { getNearbyPlaces } from '../controllers/place.controller.js';

const router = Router();

router.post('/optimize', saveAndOptimizeRoute);
router.post('/reroute', reroute);
router.get('/user/:userId', getRouteHistory);
router.delete('/:id', deleteRoute);
router.get('/nearby', getNearbyPlaces);

export default router;