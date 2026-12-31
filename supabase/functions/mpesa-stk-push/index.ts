// Supabase Edge Function: mpesa-stk-push
// Initiates an M-Pesa Daraja STK Push (Lipa Na M-Pesa Online) for Paybill or Till.
//
// Required Supabase Secrets:
//   MPESA_ENV              = "sandbox" | "production"
//   MPESA_CONSUMER_KEY     = "<Daraja Consumer Key>"
//   MPESA_CONSUMER_SECRET  = "<Daraja Consumer Secret>"
//   MPESA_SHORTCODE        = "<Paybill Number or Store Number / Head Office>"
//   MPESA_PARTY_B          = "<Paybill Number OR Till Number (optional; defaults to MPESA_SHORTCODE)>"
//   MPESA_TRANSACTION_TYPE = "CustomerPayBillOnline" | "CustomerBuyGoodsOnline"
//   MPESA_PASSKEY          = "<Daraja Lipa Na M-Pesa Passkey>"
//   MPESA_CALLBACK_URL     = "https://<project-ref>.supabase.co/functions/v1/mpesa-callback"

export { };

declare const Deno: {
  env: { get(key: string): string | undefined };
  serve: (handler: (req: Request) => Response | Promise<Response>) => void;
};

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function getEatTimestamp(): string {
  // Kenya Time (UTC+3)
  const eat = new Date(Date.now() + 3 * 60 * 60 * 1000);
  const pad = (n: number) => n.toString().padStart(2, '0');
  return (
    eat.getUTCFullYear().toString() +
    pad(eat.getUTCMonth() + 1) +
    pad(eat.getUTCDate()) +
    pad(eat.getUTCHours()) +
    pad(eat.getUTCMinutes()) +
    pad(eat.getUTCSeconds())
  );
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const { phoneNumber, amount, accountReference, transactionDesc } = await req.json();

    if (!phoneNumber || !amount || Number(amount) <= 0) {
      return new Response(
        JSON.stringify({ error: 'Valid phoneNumber and amount > 0 are required.' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    const env = Deno.env.get('MPESA_ENV') ?? 'sandbox';
    const baseUrl =
      env === 'production'
        ? 'https://api.safaricom.co.ke'
        : 'https://sandbox.safaricom.co.ke';

    const consumerKey = Deno.env.get('MPESA_CONSUMER_KEY') ?? '';
    const consumerSecret = Deno.env.get('MPESA_CONSUMER_SECRET') ?? '';
    const shortCode = Deno.env.get('MPESA_SHORTCODE') ?? '';
    const partyB = Deno.env.get('MPESA_PARTY_B') || shortCode;
    const transactionType =
      Deno.env.get('MPESA_TRANSACTION_TYPE') ?? 'CustomerPayBillOnline';
    const passkey = Deno.env.get('MPESA_PASSKEY') ?? '';
    const callbackUrl = Deno.env.get('MPESA_CALLBACK_URL') ?? '';

    if (!consumerKey || !consumerSecret || !shortCode || !passkey || !callbackUrl) {
      return new Response(
        JSON.stringify({
          error: 'M-Pesa server secrets are not configured in Supabase.',
        }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    // 1. OAuth Token
    const basicAuth = btoa(`${consumerKey}:${consumerSecret}`);
    const tokenRes = await fetch(
      `${baseUrl}/oauth/v1/generate?grant_type=client_credentials`,
      { headers: { Authorization: `Basic ${basicAuth}` } },
    );
    const tokenData = await tokenRes.json();
    const accessToken = tokenData.access_token;

    if (!accessToken) {
      return new Response(
        JSON.stringify({ error: 'Failed to authenticate with Safaricom Daraja.', details: tokenData }),
        { status: 502, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    // 2. STK Push Payload
    const timestamp = getEatTimestamp();
    const password = btoa(`${shortCode}${passkey}${timestamp}`);
    const roundedAmount = Math.ceil(Number(amount));

    const stkPayload = {
      BusinessShortCode: shortCode,
      Password: password,
      Timestamp: timestamp,
      TransactionType: transactionType,
      Amount: roundedAmount,
      PartyA: phoneNumber,
      PartyB: partyB,
      PhoneNumber: phoneNumber,
      CallBackURL: callbackUrl,
      AccountReference: (accountReference ?? 'GalaxyThuo').toString().slice(0, 12),
      TransactionDesc: (transactionDesc ?? 'GalaxyThuo POS Payment').toString().slice(0, 20),
    };

    const stkRes = await fetch(`${baseUrl}/mpesa/stkpush/v1/processrequest`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(stkPayload),
    });

    const stkData = await stkRes.json();

    if (!stkRes.ok || stkData.ResponseCode !== '0') {
      return new Response(
        JSON.stringify({
          error: stkData.errorMessage || stkData.ResponseDescription || 'STK Push failed.',
          details: stkData,
        }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    return new Response(JSON.stringify(stkData), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: err instanceof Error ? err.message : String(err) }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
