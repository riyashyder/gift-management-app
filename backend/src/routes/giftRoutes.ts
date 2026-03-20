import { Router } from 'express';
import { GiftController } from '../controllers/giftController';
import { UserController } from '../controllers/userController';
import { EventController } from '../controllers/eventController';

const router = Router();

// User endpoints
router.post('/user/create', UserController.create);
router.post('/user/login', UserController.login);
router.get('/users', UserController.getAll);
router.get('/user/:id', UserController.getById);

// Event endpoints
router.post('/event/create', EventController.create);
router.get('/events', EventController.getAll);
router.get('/event/:id', EventController.getById);

// Gift endpoints
router.post('/gift/create', GiftController.create);
router.post('/gift/unlock', GiftController.unlock);
router.get('/gift/status/:gift_id', GiftController.getStatus);
router.get('/gift/user/:user_id', GiftController.getByUser);
router.post('/gift/share', GiftController.share);
router.post('/gift/redeem', GiftController.redeem);
router.get('/gift/all', GiftController.getAll);

export default router;
