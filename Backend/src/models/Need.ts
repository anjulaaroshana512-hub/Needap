import mongoose, { Document, Schema } from 'mongoose';

export interface INeed extends Document {
  category: string;
  subcategory: string;
  name: string;
  address?: string;
  rating?: number;
  ratingCount?: number;
  isOpen?: boolean;
  openingHours?: string;
  osmId?: string;
  location: {
    type: 'Point';
    coordinates: [number, number];
  };
}

const needSchema: Schema<INeed> = new Schema(
  {
    category: {
      type: String,
      required: [true, 'Category is required'],
      trim: true,
      index: true,
    },
    subcategory: {
      type: String,
      required: [true, 'Subcategory is required'],
      trim: true,
    },
    name: {
      type: String,
      required: [true, 'Need/Place name is required'],
      trim: true,
    },
    address: {
      type: String,
      trim: true,
    },
    rating: {
      type: Number,
      min: 0,
      max: 5,
      default: 0,
    },
    ratingCount: {
      type: Number,
      default: 0,
    },
    isOpen: {
      type: Boolean,
      default: true,
    },
    openingHours: {
      type: String,
    },
    osmId: {
      type: String,
      index: true,
    },
    location: {
      type: {
        type: String,
        enum: ['Point'],
        required: true,
        default: 'Point',
      },
      coordinates: {
        type: [Number],
        required: true,
        validate: {
          validator: (v: number[]) =>
            Array.isArray(v) &&
            v.length === 2 &&
            Math.abs(v[0]) <= 180 &&
            Math.abs(v[1]) <= 90,
          message: 'Coordinates must be [longitude, latitude].',
        },
      },
    },
  },
  { timestamps: true }
);

needSchema.index({ location: '2dsphere' });
needSchema.index({ category: 1, rating: -1 });

export default mongoose.model<INeed>('Need', needSchema);