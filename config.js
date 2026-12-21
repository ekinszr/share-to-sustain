/*
  Share to Sustain settings.
  Leave supabaseUrl and supabaseAnonKey empty to run in demo mode
  (pieces and reactions stay in the visitor's browser).
  Fill them in from Supabase → Project Settings → API to go live.
  The anon (public) key is meant to be public. Never put the service_role key here.
*/
window.S2S_CONFIG = {
  supabaseUrl: "",
  supabaseAnonKey: "",
  // Show the 24 illustrative sample pieces next to real ones.
  showSamples: true
};
