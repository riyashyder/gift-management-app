import mongoose, { Schema, model, Document } from 'mongoose';

// ─── Interfaces ───

export interface IUser extends Document {
    name: string;
    phone: string;
    role: 'guest' | 'host' | 'admin';
    created_at: Date;
}

export interface IEvent extends Document {
    event_name: string;
    event_date: string;
    created_at: Date;
}

export interface IGift extends Document {
    event_id: string;
    guest_id: string;
    qr_token: string;
    status: 'locked' | 'unlocked' | 'redeemed';
    unlocked_at: Date | null;
    redeemed_at: Date | null;
    redeemed_by: string | null;
    created_at: Date;
}

export interface IGiftShare extends Document {
    gift_id: string;
    shared_by: string;
    shared_to_phone: string | null;
    shared_at: Date;
    is_valid: boolean;
}

// ─── Helpers ───
const schemaOptions = {
    toJSON: { 
        virtuals: true,
        transform: (doc: any, ret: any) => {
            ret.id = ret._id.toString();
            delete ret._id;
            delete ret.__v;
            return ret;
        }
    },
    toObject: { virtuals: true }
};

// ─── Schemas ───

const UserSchema = new Schema<IUser>({
    name: { type: String, required: true },
    phone: { type: String, required: true, unique: true },
    role: { type: String, enum: ['guest', 'host', 'admin'], required: true },
    created_at: { type: Date, default: Date.now }
}, schemaOptions);

const EventSchema = new Schema<IEvent>({
    event_name: { type: String, required: true },
    event_date: { type: String, required: true },
    created_at: { type: Date, default: Date.now }
}, schemaOptions);

const GiftSchema = new Schema<IGift>({
    event_id: { type: String, required: true },
    guest_id: { type: String, required: true },
    qr_token: { type: String, required: true, unique: true },
    status: { type: String, enum: ['locked', 'unlocked', 'redeemed'], default: 'locked' },
    unlocked_at: { type: Date, default: null },
    redeemed_at: { type: Date, default: null },
    redeemed_by: { type: String, default: null },
    created_at: { type: Date, default: Date.now }
}, schemaOptions);

const GiftShareSchema = new Schema<IGiftShare>({
    gift_id: { type: String, required: true },
    shared_by: { type: String, required: true },
    shared_to_phone: { type: String, default: null },
    shared_at: { type: Date, default: Date.now },
    is_valid: { type: Boolean, default: true }
}, schemaOptions);

// ─── Models ───

const MongooseUser = model<IUser>('User', UserSchema);
const MongooseEvent = model<IEvent>('Event', EventSchema);
const MongooseGift = model<IGift>('Gift', GiftSchema);
const MongooseGiftShare = model<IGiftShare>('GiftShare', GiftShareSchema);

// ─── Compatibility Layer ───

export const UserModel = {
    async create(name: string, phone: string, role: 'guest' | 'host' | 'admin') {
        return await MongooseUser.create({ name, phone, role });
    },

    async findById(id: string) {
        if (!mongoose.Types.ObjectId.isValid(id)) return null;
        return await MongooseUser.findById(id);
    },

    async findAll() {
        return await MongooseUser.find();
    },

    async findByRole(role: 'guest' | 'host' | 'admin') {
        return await MongooseUser.find({ role });
    },

    async findByPhone(phone: string) {
        return await MongooseUser.findOne({ phone });
    }
};

export const EventModel = {
    async create(event_name: string, event_date: string) {
        return await MongooseEvent.create({ event_name, event_date });
    },

    async findById(id: string) {
        if (!mongoose.Types.ObjectId.isValid(id)) return null;
        return await MongooseEvent.findById(id);
    },

    async findAll() {
        return await MongooseEvent.find().sort({ created_at: -1 });
    }
};

export const GiftModel = {
    async create(event_id: string, guest_id: string, qr_token: string) {
        return await MongooseGift.create({
            event_id,
            guest_id,
            qr_token,
            status: 'locked'
        });
    },

    async findById(id: string) {
        if (!mongoose.Types.ObjectId.isValid(id)) return null;
        return await MongooseGift.findById(id);
    },

    async findByQrToken(qr_token: string) {
        return await MongooseGift.findOne({ qr_token });
    },

    async findByGuestId(guest_id: string) {
        return await MongooseGift.find({ guest_id });
    },

    async unlock(id: string) {
        if (!mongoose.Types.ObjectId.isValid(id)) return null;
        return await MongooseGift.findByIdAndUpdate(
            id,
            { status: 'unlocked', unlocked_at: new Date() },
            { new: true }
        );
    },

    async redeem(id: string, redeemed_by: string) {
        if (!mongoose.Types.ObjectId.isValid(id)) return null;
        return await MongooseGift.findByIdAndUpdate(
            id,
            { status: 'redeemed', redeemed_at: new Date(), redeemed_by },
            { new: true }
        );
    },

    async findAll() {
        return await MongooseGift.find();
    }
};

export const GiftShareModel = {
    async create(gift_id: string, shared_by: string, shared_to_phone?: string) {
        return await MongooseGiftShare.create({
            gift_id,
            shared_by,
            shared_to_phone: shared_to_phone || null
        });
    },

    async invalidateAllForGift(gift_id: string) {
        await MongooseGiftShare.updateMany({ gift_id }, { is_valid: false });
    },

    async findByGiftId(gift_id: string) {
        return await MongooseGiftShare.find({ gift_id });
    }
};

export { MongooseUser as UserRepo, MongooseEvent as EventRepo, MongooseGift as GiftRepo, MongooseGiftShare as GiftShareRepo };
