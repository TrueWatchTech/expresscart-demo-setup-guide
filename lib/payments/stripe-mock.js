/**
 * Mock Stripe SDK for emulating Stripe payments without network calls
 * Used when STRIPE_EMULATION_ENABLED=true
 */

class MockStripe {
  constructor(options) {
    this.secretKey = options && options.secretKey ? options.secretKey : 'sk_mock_';
    this.mockMode = process.env.STRIPE_EMULATION_MODE || 'success';
    this.mockErrorMessage = process.env.STRIPE_EMULATION_ERROR_MESSAGE || 'Emulated Stripe failure';

    // Initialize mock resources
    this.customers = new MockCustomerResource(this);
    this.paymentIntents = new MockPaymentIntentResource(this);
    this.paymentMethods = new MockPaymentMethodResource(this);
    this.subscriptions = new MockSubscriptionResource(this);
  }
}

class MockCustomerResource {
  constructor(stripeInstance) {
    this.stripe = stripeInstance;
  }

  async list(params) {
    // Return empty customer list by default
    return {
      data: []
    };
  }

  async create(params) {
    // Return a mock customer object
    const customerId = `cus_mock_${Math.random().toString(36).substr(2, 9)}`;
    return {
      id: customerId,
      email: params.email,
      name: params.name,
      description: params.description
    };
  }

  async update(customerId, params) {
    // Return updated customer
    return {
      id: customerId,
      email: params.email || `customer_${customerId}@example.com`,
      name: params.name || `Customer ${customerId}`,
      invoice_settings: params.invoice_settings || {}
    };
  }
}

class MockPaymentIntentResource {
  constructor(stripeInstance) {
    this.stripe = stripeInstance;
  }

  async create(params) {
    if (this.stripe.mockMode === 'failure') {
      throw new Error(this.stripe.mockErrorMessage);
    }

    // Return a mock payment intent
    const paymentIntentId = `pi_mock_${Math.random().toString(36).substr(2, 9)}`;
    return {
      id: paymentIntentId,
      client_secret: `${paymentIntentId}_secret_mock`,
      status: 'succeeded',
      amount: params.amount,
      currency: params.currency,
      payment_method_types: params.payment_method_types,
      customer: params.customer,
      metadata: params.metadata || {},
      payment_method: `pm_mock_${Math.random().toString(36).substr(2, 9)}`
    };
  }

  async retrieve(paymentIntentId) {
    if (this.stripe.mockMode === 'failure') {
      throw new Error(this.stripe.mockErrorMessage);
    }

    // Return a mock retrieved payment intent
    return {
      id: paymentIntentId,
      client_secret: `${paymentIntentId}_secret_mock`,
      status: 'succeeded',
      amount: 1000, // mock amount
      currency: 'usd',
      payment_method_types: ['card'],
      customer: `cus_mock_${Math.random().toString(36).substr(2, 9)}`,
      metadata: {
        paymentType: 'single'
      },
      payment_method: `pm_mock_${Math.random().toString(36).substr(2, 9)}`
    };
  }
}

class MockPaymentMethodResource {
  constructor(stripeInstance) {
    this.stripe = stripeInstance;
  }

  async attach(paymentMethodId, params) {
    if (this.stripe.mockMode === 'failure') {
      throw new Error(this.stripe.mockErrorMessage);
    }

    // Return attached payment method
    return {
      id: paymentMethodId,
      customer: params.customer
    };
  }
}

class MockSubscriptionResource {
  constructor(stripeInstance) {
    this.stripe = stripeInstance;
  }

  async create(params) {
    if (this.stripe.mockMode === 'failure') {
      throw new Error(this.stripe.mockErrorMessage);
    }

    // Return a mock subscription
    const subscriptionId = `sub_mock_${Math.random().toString(36).substr(2, 9)}`;
    return {
      id: subscriptionId,
      customer: params.customer,
      items: params.items,
      metadata: params.metadata || {},
      status: 'active'
    };
  }
}

// Factory function to create Stripe instance (matches real Stripe SDK pattern)
function createStripeApi(key, options) {
  return new MockStripe(options);
}

// For CommonJS compatibility
module.exports = createStripeApi;
// Also export the constructor for potential direct use
module.exports.Stripe = MockStripe;