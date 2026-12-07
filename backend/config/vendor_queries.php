<?php

/*
|--------------------------------------------------------------------------
| Buyers' WhatsApp queries to grocery vendors
|--------------------------------------------------------------------------
*/

return [

    /*
    | Who delivers a query: "amica" sends it on WhatsApp as a text message
    | through the AMICA panel (see services.amica_whatsapp); "log" writes it
    | to the log for local development.
    |
    | WhatsApp only delivers a text message to someone who has messaged the
    | business number in the last 24 hours. Vendors that haven't get nothing
    | until a query template is approved.
    */
    'sender' => env('QUERY_SENDER', 'log'),

    /*
    | WhatsApp numbers for the two demo vendors the seeder creates, comma
    | separated. Placeholders if unset.
    */
    'demo_vendor_phones' => array_values(array_filter(array_map(
        'trim',
        explode(',', (string) env('QUERY_DEMO_VENDOR_PHONES', '')),
    ))),

    // Most vendors and items one query may carry.
    'max_vendors' => 5,
    'max_items' => 20,

];
