import { Request, Response } from 'express';
import { EventModel } from '../models/giftModel';

export const EventController = {
    async create(req: Request, res: Response): Promise<void> {
        try {
            const { event_name, event_date } = req.body;
            if (!event_name || !event_date) {
                res.status(400).json({ error: 'event_name and event_date are required' });
                return;
            }
            const event = await EventModel.create(event_name, event_date);
            res.status(201).json({ message: 'Event created successfully', event });
        } catch (error) {
            console.error('Error creating event:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    async getAll(req: Request, res: Response): Promise<void> {
        try {
            const events = await EventModel.findAll();
            res.status(200).json({ events });
        } catch (error) {
            console.error('Error getting events:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    async getById(req: Request, res: Response): Promise<void> {
        try {
            const id = req.params.id as string;
            const event = await EventModel.findById(id);
            if (!event) {
                res.status(404).json({ error: 'Event not found' });
                return;
            }
            res.status(200).json({ event });
        } catch (error) {
            console.error('Error getting event:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    }
};
