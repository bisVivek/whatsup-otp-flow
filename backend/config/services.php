<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Third Party Services
    |--------------------------------------------------------------------------
    |
    | This file is for storing the credentials for third party services such
    | as Resend, Postmark, AWS, and more. This file provides the de facto
    | location for this type of information, allowing packages to have
    | a conventional file to locate the various service credentials.
    |
    */

    'postmark' => [
        'key' => env('POSTMARK_API_KEY'),
    ],

    'resend' => [
        'key' => env('RESEND_API_KEY'),
    ],

    'ses' => [
        'key' => env('AWS_ACCESS_KEY_ID'),
        'secret' => env('AWS_SECRET_ACCESS_KEY'),
        'region' => env('AWS_DEFAULT_REGION', 'us-east-1'),
    ],

    /*
    | WhatsApp sign in codes straight through Meta's WhatsApp Cloud API. The
    | template must be an approved "Authentication" template with a
    | copy-code button. The phone number id and a permanent System User
    | token come from Meta Business Manager.
    */
    'meta_whatsapp' => [
        'graph_url' => env('META_WHATSAPP_GRAPH_URL', 'https://graph.facebook.com'),
        'graph_version' => env('META_WHATSAPP_GRAPH_VERSION', 'v23.0'),
        'phone_number_id' => env('META_WHATSAPP_PHONE_NUMBER_ID'),
        'access_token' => env('META_WHATSAPP_ACCESS_TOKEN'),
        'template' => env('META_WHATSAPP_OTP_TEMPLATE', 'login_otp'),
        'language' => env('META_WHATSAPP_TEMPLATE_LANGUAGE', 'en'),
        'timeout' => (int) env('META_WHATSAPP_TIMEOUT', 10),
    ],

    /*
    | WhatsApp sign in codes through the AMICA panel. The template must be
    | an approved WhatsApp "Authentication" template with a copy-code button.
    */
    'amica_whatsapp' => [
        'base_url' => env('AMICA_WHATSAPP_BASE_URL', 'https://chat.growwithamica.com'),
        'send_path' => env('AMICA_WHATSAPP_SEND_PATH'),
        'api_key' => env('AMICA_WHATSAPP_API_KEY'),
        'template' => env('AMICA_WHATSAPP_OTP_TEMPLATE', 'login_otp'),
        'language' => env('AMICA_WHATSAPP_TEMPLATE_LANGUAGE', 'en'),
        'timeout' => (int) env('AMICA_WHATSAPP_TIMEOUT', 10),
        // Approved "Utility" template for vendor queries, five body params:
        // buyer, WhatsApp, items, budget, note. Unset: plain text, which
        // only reaches vendors who messaged the business in the last 24h.
        'query_template' => env('AMICA_WHATSAPP_QUERY_TEMPLATE'),
        // Exactly as the template was approved in, e.g. en_US.
        'query_language' => env('AMICA_WHATSAPP_QUERY_TEMPLATE_LANGUAGE', env('AMICA_WHATSAPP_TEMPLATE_LANGUAGE', 'en')),
    ],

    'slack' => [
        'notifications' => [
            'bot_user_oauth_token' => env('SLACK_BOT_USER_OAUTH_TOKEN'),
            'channel' => env('SLACK_BOT_USER_DEFAULT_CHANNEL'),
        ],
    ],

];
