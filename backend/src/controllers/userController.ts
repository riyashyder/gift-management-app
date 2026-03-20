import { Request, Response } from 'express';
import { UserModel } from '../models/giftModel';

export const UserController = {
    async create(req: Request, res: Response): Promise<void> {
        try {
            const { name, phone, role } = req.body;
            if (!name || !phone || !role) {
                res.status(400).json({ error: 'name, phone, and role are required' });
                return;
            }
            if (!['guest', 'host', 'admin'].includes(role)) {
                res.status(400).json({ error: 'role must be guest, host or admin' });
                return;
            }

            const existingUser = await UserModel.findByPhone(phone);
            if (existingUser) {
                res.status(400).json({ error: 'A user with this phone number already exists' });
                return;
            }

            const user = await UserModel.create(name, phone, role);
            res.status(201).json({ message: 'User created successfully', user });
        } catch (error) {
            console.error('Error creating user:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    async getAll(req: Request, res: Response): Promise<void> {
        try {
            const users = await UserModel.findAll();
            res.status(200).json({ users });
        } catch (error) {
            console.error('Error getting users:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    async getById(req: Request, res: Response): Promise<void> {
        try {
            const id = req.params.id as string;
            const user = await UserModel.findById(id);
            if (!user) {
                res.status(404).json({ error: 'User not found' });
                return;
            }
            res.status(200).json({ user });
        } catch (error) {
            console.error('Error getting user:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    },

    async login(req: Request, res: Response): Promise<void> {
        try {
            const { phone } = req.body;
            if (!phone) {
                res.status(400).json({ error: 'phone is required' });
                return;
            }
            const user = await UserModel.findByPhone(phone);
            if (!user) {
                res.status(404).json({ error: 'No user found with this phone number' });
                return;
            }
            res.status(200).json({ message: 'Login successful', user });
        } catch (error) {
            console.error('Error logging in:', error);
            res.status(500).json({ error: 'Internal server error' });
        }
    }
};
