const express = require('express');
const cors = require('cors');
require('dotenv').config();

// Initialize Stripe with secret key from .env
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY);

const app = express();
app.use(cors());
app.use(express.json());

/**
 * Health check endpoint
 */
app.get('/health', (req, res) => {
  res.status(200).json({ status: 'ok', message: 'Stripe backend is running.' });
});

/**
 * POST /create-payment-intent
 * Creates a Stripe Payment Intent, Customer, and Ephemeral Key for Flutter Payment Sheet.
 * Request Body: { amount: number, currency: string (optional) }
 */
app.post('/create-payment-intent', async (req, res) => {
  try {
    const { amount, currency } = req.body;

    if (!amount || isNaN(amount) || amount <= 0) {
      return res.status(400).json({ error: 'Valid amount is required' });
    }

    // 1. Create a Stripe Customer
    const customer = await stripe.customers.create();

    // 2. Create an Ephemeral Key for the Customer (required for Stripe Payment Sheet)
    const ephemeralKey = await stripe.ephemeralKeys.create(
      { customer: customer.id },
      { apiVersion: '2023-10-16' } // Safe standard API version for client SDK compatibility
    );

    // 3. Create a PaymentIntent
    // Stripe expects amount in subunits (e.g. cents/piastres), so we multiply by 100
    const paymentIntent = await stripe.paymentIntents.create({
      amount: Math.round(parseFloat(amount) * 100),
      currency: currency || 'egp',
      customer: customer.id,
      automatic_payment_methods: {
        enabled: true,
      },
    });

    res.status(200).json({
      paymentIntent: paymentIntent.client_secret,
      paymentIntentId: paymentIntent.id,
      ephemeralKey: ephemeralKey.secret,
      customer: customer.id,
      publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || ''
    });
  } catch (error) {
    console.error('Error creating payment intent:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /refund-payment
 * Requests a refund for a successful booking payment intent.
 * Request Body: { paymentIntentId: string }
 */
app.post('/refund-payment', async (req, res) => {
  try {
    const { paymentIntentId } = req.body;

    if (!paymentIntentId) {
      return res.status(400).json({ error: 'paymentIntentId is required' });
    }

    console.log(`Initiating refund for payment intent: ${paymentIntentId}`);

    // Create Stripe refund
    const refund = await stripe.refunds.create({
      payment_intent: paymentIntentId,
    });

    res.status(200).json({
      success: true,
      refundId: refund.id,
      status: refund.status,
      amount: refund.amount / 100, // convert back to standard currency units
      currency: refund.currency,
    });
  } catch (error) {
    console.error('Error processing refund:', error);
    res.status(500).json({ error: error.message });
  }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Stripe server running on port ${PORT}`);
});
