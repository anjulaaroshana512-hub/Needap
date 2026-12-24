import 'dotenv/config';
import express, { Application, Request, Response } from 'express';
import cors from 'cors';
import connectDB from './config/db.js';
import routeRoutes from './routes/routes.js';

const app: Application = express();
const PORT = process.env.PORT || 5000;

app.use(cors());
app.use(express.json({ limit: '1mb' }));

app.use((req: Request, _res: Response, next) => {
  console.log(`${new Date().toISOString()}  ${req.method} ${req.originalUrl}`);
  next();
});

app.get('/', (_req: Request, res: Response) => {
  res.status(200).json({
    success: true,
    message: 'Needap Backend API (Google Maps Demo Key) is running!',
    pid: process.pid,
    services: {
      routing: 'Routes API – Compute Routes',
      geocoding: 'Geocoding API v4',
      places: 'Places API (New)',
      map_ui: 'Flutter: flutter_map (OpenStreetMap tiles)',
    },
  });
});

app.use('/api/routes', routeRoutes);

const start = async () => {
  try {
    await connectDB();

    app.listen(PORT, (error?: Error) => {
      if (error) {
        console.error(`❌ Could not listen on port ${PORT}: ${error.message}`);
        console.error('   Another process is using this port. Stop it, or change PORT in .env.');
        process.exit(1);
      }
      console.log(`🚀 Server is running on http://localhost:${PORT} (pid ${process.pid})`);
    });
  } catch (err) {
    console.error('❌ Failed to start server:', err);
    process.exit(1);
  }
};

start();