import { Router } from 'express';
import {
  saveAndOptimizeRoute,
  getRouteHistory,
  deleteRoute,
} from '../controllers/route.controller.js';
import { getNearbyPlaces } from '../controllers/place.controller.js';

const router = Router();

router.post('/optimize', saveAndOptimizeRoute);
router.get('/user/:userId', getRouteHistory);
router.delete('/:id', deleteRoute);
router.get('/nearby', getNearbyPlaces);

export default router;