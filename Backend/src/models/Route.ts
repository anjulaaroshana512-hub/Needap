import mongoose, { Document, Schema } from 'mongoose';

export interface IRoute extends Document {
  userId?: mongoose.Types.ObjectId;
  selectedStops: string[];
  orderedStops: string[];
  travelMode: string;
  optimizedPath?: object;
  alternatives?: object[];
  createdAt: Date;
}

const routeSchema: Schema<IRoute> = new Schema({
  userId: {
    type: mongoose.Schema.Types.ObjectId,
    ref: 'User',
    required: false,
  },
  selectedStops: {
    type: [String],
    required: [true, 'Selected stops are required'],
  },
  orderedStops: {
    type: [String],
    default: [],
  },
  travelMode: {
    type: String,
    enum: ['Car', 'Bike', 'Walk', 'Van', 'Three-Wheeler'],
    required: [true, 'Travel mode is required'],
  },
  optimizedPath: {
    type: Object,
  },
  alternatives: {
    type: [Object],
    default: [],
  },
  createdAt: {
    type: Date,
    default: Date.now,
  },
});

export default mongoose.model<IRoute>('Route', routeSchema);