// Supabase Edge Function: mpesa-callback
// Receives asynchronous STK Push payment confirmation callbacks from Safaricom Daraja.

export {};

declare const Deno: {
  serve: (handler: (req: Request) => Response | Promise<Response>) => void;
};

Deno.serve(async (req: Request) => {
  try {
    const payload = await req.json();
    const stkCallback = payload?.Body?.stkCallback;
    console.log('M-Pesa STK Callback received:', JSON.stringify(stkCallback ?? payload));

    return new Response(
      JSON.stringify({ ResultCode: 0, ResultDesc: 'Accepted' }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    console.error('M-Pesa callback parse error:', err);
    return new Response(
      JSON.stringify({ ResultCode: 0, ResultDesc: 'Accepted' }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    );
  }
});
