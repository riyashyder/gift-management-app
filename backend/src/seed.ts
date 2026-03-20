import { initDatabase } from './config/database';
import { UserModel, EventModel, GiftModel } from './models/giftModel';
import { v4 as uuidv4 } from 'uuid';

async function seed() {
    await initDatabase();

    console.log('🌱 Seeding database...\n');

    // Create demo users
    const guest1 = UserModel.create('Alice Guest', '+91 9876543210', 'guest');
    const guest2 = UserModel.create('Bob Guest', '+91 9876543211', 'guest');
    const host1 = UserModel.create('Charlie Host', '+91 9876543212', 'host');

    console.log('✅ Created users:');
    console.log(`   Guest 1: ${guest1.name} (${guest1.id})`);
    console.log(`   Guest 2: ${guest2.name} (${guest2.id})`);
    console.log(`   Host 1:  ${host1.name} (${host1.id})`);

    // Create demo event
    const event1 = EventModel.create('Annual Gala 2026', '2026-04-15T18:00:00Z');
    console.log(`\n✅ Created event: ${event1.event_name} (${event1.id})`);

    // Create demo gifts
    const gift1 = GiftModel.create(event1.id, guest1.id, `GIFT-${uuidv4()}`);
    const gift2 = GiftModel.create(event1.id, guest2.id, `GIFT-${uuidv4()}`);

    console.log('\n✅ Created gifts:');
    console.log(`   Gift 1: ${gift1.id} -> ${guest1.name} [${gift1.qr_token}]`);
    console.log(`   Gift 2: ${gift2.id} -> ${guest2.name} [${gift2.qr_token}]`);

    console.log('\n🎉 Seeding complete!');
    console.log('\n📋 Quick reference for testing:');
    console.log(`   Guest ID:  ${guest1.id}`);
    console.log(`   Host ID:   ${host1.id}`);
    console.log(`   Event ID:  ${event1.id}`);
    console.log(`   Gift ID:   ${gift1.id}`);
    console.log(`   QR Token:  ${gift1.qr_token}`);
}

seed().catch(console.error);
