CREATE CHANGEFEED FOR TABLE target.public.orders, TABLE target.public.order_fills
INTO 'webhook-https://host.containers.internal:30004/APP_USER?insecure_tls_skip_verify=true'
WITH
    updated,  
    resolved = '1s',       
    min_checkpoint_frequency = '250ms', 
    initial_scan = 'no';
