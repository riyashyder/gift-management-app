import { Request, Response } from 'express';
import { v4 as uuidv4 } from 'uuid';
import { GiftModel, GiftShareModel, UserModel, EventModel } from '../models/giftModel';

export const GiftController = {
    /**
     * POST /api/gift/create
     * Body: { guest_id, event_id }
     * Creates a new gift with a unique QR token
     */
    async create(req: Request, res: Response): Promise<void> {
        try {
            const { guest_id, event_id } = req.body;

            if (!guest_id || !event_id) {
                res.status(400).json({ error: 'guest_id and event_id are required' });
                return;
            }

            // Verify guest exists
            const guest = await UserModel.findById(guest_id);
            if (!guest) {
                res.status(404).json({ error: 'Guest not found' });
                return;
            }

            // Verify event exists
            const event = await EventModel.findById(event_id);
            if (!event) {
                res.status(404).json({ error: 'Event not found' });
                return;
            }

            // Generate unique QR token
            const qr_token = `GIFT-${uuidv4()}`;

            const gift = await GiftModel.create(event_id, guest_id, qr_token);

            res.status(201).json({
                message: 'Gift created successfully',
                gift,
            });
        } catch (error) {
            console.error('Error creating gift:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * POST /api/gift/unlock
     * Body: { gift_id }
     * Unlocks a gift after the scratch interaction
     */
    async unlock(req: Request, res: Response): Promise<void> {
        try {
            const { gift_id } = req.body;

            if (!gift_id) {
                res.status(400).json({ error: 'gift_id is required' });
                return;
            }

            const gift = await GiftModel.findById(gift_id);
            if (!gift) {
                res.status(404).json({ error: 'Gift not found' });
                return;
            }

            if (gift.status === 'unlocked') {
                res.status(400).json({ error: 'Gift is already unlocked' });
                return;
            }

            if (gift.status === 'redeemed') {
                res.status(400).json({ error: 'Gift has already been redeemed' });
                return;
            }

            const updatedGift = await GiftModel.unlock(gift_id);
            if (!updatedGift) {
                res.status(400).json({ error: 'Unable to unlock gift' });
                return;
            }

            res.status(200).json({
                message: 'Gift unlocked successfully',
                gift: updatedGift,
            });
        } catch (error) {
            console.error('Error unlocking gift:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * GET /api/gift/status/:gift_id
     * Returns the current status of a gift
     */
    async getStatus(req: Request, res: Response): Promise<void> {
        try {
            const gift_id = req.params.gift_id as string;

            const gift = await GiftModel.findById(gift_id);
            if (!gift) {
                res.status(404).json({ error: 'Gift not found' });
                return;
            }

            res.status(200).json({ gift });
        } catch (error) {
            console.error('Error getting gift status:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * POST /api/gift/share
     * Body: { gift_id, shared_by, shared_to_phone? }
     * Records a gift share event
     */
    async share(req: Request, res: Response): Promise<void> {
        try {
            const { gift_id, shared_by, shared_to_phone } = req.body;

            if (!gift_id || !shared_by) {
                res.status(400).json({ error: 'gift_id and shared_by are required' });
                return;
            }

            const gift = await GiftModel.findById(gift_id);
            if (!gift) {
                res.status(404).json({ error: 'Gift not found' });
                return;
            }

            if (gift.status === 'locked') {
                res.status(400).json({ error: 'QR not yet unlocked' });
                return;
            }

            if (gift.status === 'redeemed') {
                res.status(400).json({ error: 'Gift has already been redeemed' });
                return;
            }

            const share = await GiftShareModel.create(gift_id, shared_by, shared_to_phone);

            res.status(201).json({
                message: 'Gift shared successfully',
                share,
            });
        } catch (error) {
            console.error('Error sharing gift:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * POST /api/gift/redeem
     * Body: { qr_token, host_id }
     * Redeems a gift via QR scanner, invalidates all shares
     */
    async redeem(req: Request, res: Response): Promise<void> {
        try {
            const { qr_token, host_id } = req.body;

            if (!qr_token || !host_id) {
                res.status(400).json({ error: 'qr_token and host_id are required' });
                return;
            }

            // Find gift by QR token
            const gift = await GiftModel.findByQrToken(qr_token);
            if (!gift) {
                res.status(404).json({ error: 'Gift not found' });
                return;
            }

            // Edge case: QR scanned before unlock
            if (gift.status === 'locked') {
                res.status(400).json({ error: 'QR not yet unlocked' });
                return;
            }

            // Edge case: Double scan
            if (gift.status === 'redeemed') {
                res.status(400).json({ error: 'Gift already redeemed' });
                return;
            }

            // Verify host exists
            const host = await UserModel.findById(host_id);
            if (!host || host.role !== 'host') {
                res.status(403).json({ error: 'Only hosts can redeem gifts' });
                return;
            }

            // Mark as redeemed (id is a property or can use gift._id)
            const redeemedGift = await GiftModel.redeem(gift.id, host_id);
            if (!redeemedGift) {
                res.status(400).json({ error: 'Unable to redeem gift' });
                return;
            }

            // Invalidate all shared copies
            await GiftShareModel.invalidateAllForGift(gift.id);

            res.status(200).json({
                message: 'Gift redeemed successfully',
                gift: redeemedGift,
            });
        } catch (error) {
            console.error('Error redeeming gift:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * GET /api/gift/user/:user_id
     * Returns all gifts for a specific user
     */
    async getByUser(req: Request, res: Response): Promise<void> {
        try {
            const user_id = req.params.user_id as string;

            if (!user_id) {
                res.status(400).json({ error: 'user_id is required' });
                return;
            }

            const gifts = await GiftModel.findByGuestId(user_id);
            res.status(200).json({ gifts });
        } catch (error) {
            console.error('Error getting user gifts:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    /**
     * GET /api/gift/all
     * Returns all gifts (for debugging/demo)
     */
    async getAll(req: Request, res: Response): Promise<void> {
        try {
            const gifts = await GiftModel.findAll();
            res.status(200).json({ gifts });
        } catch (error) {
            console.error('Error getting all gifts:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },
};
