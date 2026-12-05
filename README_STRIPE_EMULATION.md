# Stripe Emulation Instructions

## Overview
The ExpressCart application now includes Stripe emulation capability to avoid network calls during checkout. This is useful for:
- Development without internet connectivity
- Testing without hitting real Stripe API
- Avoiding crashes due to Stripe API issues

## How to Enable Stripe Emulation

### Method 1: Using Environment Variables (Recommended)
Set the following environment variables when starting the application:

```bash
# Enable emulation (default: false)
STRIPE_EMULATION_ENABLED=true

# Emulation mode: success or failure (default: success)
STRIPE_EMULATION_MODE=success

# Custom error message for failure mode (default: "Emulated Stripe failure")
STRIPE_EMULATION_ERROR_MESSAGE="Simulated Stripe connection error"
```

### Method 2: Docker Compose
To run with Stripe emulation in Docker, add the environment variables to your `docker-compose.yml` under the `expresscart` service:

```yaml
services:
  expresscart:
    # ... existing configuration ...
    environment:
      # ... existing vars ...
      STRIPE_EMULATION_ENABLED: "true"
      STRIPE_EMULATION_MODE: "success"   # or "failure"
      STRIPE_EMULATION_ERROR_MESSAGE: "Custom error message"
```

### Method 3: .env File
Create a `.env` file in the project root with:
```
STRIPE_EMULATION_ENABLED=true
STRIPE_EMULATION_MODE=success
STRIPE_EMULATION_ERROR_MESSAGE="Custom error message"
```

## Testing the Emulation

### Success Mode (default)
With `STRIPE_EMULATION_MODE=success`, the checkout flow will:
1. Create a mock customer
2. Create a mock payment intent
3. Process the order as successful
4. Send confirmation email
5. Redirect to payment complete page

### Failure Mode
With `STRIPE_EMULATION_MODE=failure`, the checkout flow will:
1. Fail at the first Stripe API call (customer list, payment intent create, etc.)
2. Show payment declined error
3. Not create an order
4. Redirect to payment page with error message

## Verification
To verify emulation is working:
1. Check console logs for Stripe-related activity (none should appear when emulation is enabled)
2. Monitor network traffic - no calls to api.stripe.com should be made
3. Test both success and failure scenarios

## Disabling Emulation
To return to real Stripe payments:
- Set `STRIPE_EMULATION_ENABLED=false`
- Or remove the environment variable
- Or comment out the lines in docker-compose.yml

## Notes
- The emulation only affects the Stripe payment gateway
- Other payment methods (Verifone, etc.) are unaffected
- All existing error handling and success flows remain identical
- No changes were made to the core payment processing logic