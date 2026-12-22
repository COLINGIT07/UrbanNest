import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const PAYPAL_BASE =
  Deno.env.get('PAYPAL_ENV') === 'live'
    ? 'https://api-m.paypal.com'
    : 'https://api-m.sandbox.paypal.com';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function getPayPalToken(): Promise<string> {
  const clientId = Deno.env.get('PAYPAL_CLIENT_ID');
  const clientSecret = Deno.env.get('PAYPAL_SECRET');

  if (!clientId || !clientSecret) {
    throw new Error('PayPal server credentials are not configured.');
  }

  const credentials = btoa(`${clientId}:${clientSecret}`);
  const response = await fetch(`${PAYPAL_BASE}/v1/oauth2/token`, {
    method: 'POST',
    headers: {
      Authorization: `Basic ${credentials}`,
      'Content-Type': 'application/x-www-form-urlencoded',
    },
    body: 'grant_type=client_credentials',
  });

  const result = await response.json();
  if (!response.ok || typeof result.access_token !== 'string') {
    console.error('PayPal token request failed:', result);
    throw new Error('PayPal could not authorize the checkout.');
  }

  return result.access_token;
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed.' }, 405);
  }

  try {
    const authorization = request.headers.get('Authorization');
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY');

    if (!authorization?.startsWith('Bearer ') || !supabaseUrl || !supabaseAnonKey) {
      return jsonResponse({ error: 'Sign in is required to start checkout.' }, 401);
    }

    const supabase = createClient(supabaseUrl, supabaseAnonKey);
    const { data: { user }, error: authError } = await supabase.auth.getUser(
      authorization.slice('Bearer '.length),
    );
    if (authError || !user) {
      return jsonResponse({ error: 'Your session is invalid. Please sign in again.' }, 401);
    }

    const body = await request.json();
    const amount = Number(body?.amount);
    const currency =
      typeof body?.currency === 'string' ? body.currency.trim().toUpperCase() : 'MYR';

    if (!Number.isFinite(amount) || amount <= 0 || !/^[A-Z]{3}$/.test(currency)) {
      return jsonResponse({ error: 'Enter a valid payment amount and currency.' }, 400);
    }

    const accessToken = await getPayPalToken();
    const paypalResponse = await fetch(`${PAYPAL_BASE}/v2/checkout/orders`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        intent: 'CAPTURE',
        purchase_units: [{
          amount: {
            currency_code: currency,
            value: amount.toFixed(2),
          },
        }],
        payment_source: {
          paypal: {
            experience_context: {
              return_url: 'https://urbannest.app/success',
              cancel_url: 'https://urbannest.app/cancel',
              user_action: 'PAY_NOW',
            },
          },
        },
      }),
    });

    const result = await paypalResponse.json();
    if (!paypalResponse.ok) {
      console.error('PayPal create-order failed:', result);
      return jsonResponse(
        { error: 'PayPal could not create the checkout order.' },
        502,
      );
    }

    return jsonResponse(result, 200);
  } catch (error) {
    console.error('create-order failed:', error);
    return jsonResponse({ error: 'Unable to start PayPal checkout.' }, 500);
  }
});
