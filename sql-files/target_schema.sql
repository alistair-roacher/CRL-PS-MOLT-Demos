  USE TARGET;
  CREATE SEQUENCE public.orders_seq START 1000000;
  CREATE SEQUENCE public.order_fills_seq START 10000000;
  CREATE TABLE public.orders (
      account_id INT8 NOT NULL,
      order_id INT8 NOT NULL DEFAULT nextval('public.orders_seq'::REGCLASS),
      symbol VARCHAR(2000) NOT NULL,
      order_started TIMESTAMP(6) NOT NULL,
      order_completed TIMESTAMP(0) NULL,
      total_shares_purchased DECIMAL NULL,
      total_cost_of_order DECIMAL NULL,
      CONSTRAINT orders_pkey PRIMARY KEY (order_id ASC)
  );
  CREATE TABLE public.order_fills (
      fill_id INT8 NOT NULL DEFAULT nextval('public.order_fills_seq'::REGCLASS),
      order_id INT8 NOT NULL,
      account_id INT8 NOT NULL,
      symbol VARCHAR(2000) NOT NULL,
      fill_time TIMESTAMP(6) NOT NULL,
      shares_filled DECIMAL NULL,
      total_cost_of_fill DECIMAL NULL,
      price_at_time_of_fill DECIMAL NULL,
      CONSTRAINT order_fills_pkey PRIMARY KEY (fill_id ASC)
  );
  
CREATE OR REPLACE VIEW public.orcl_order_fills_view
AS
  SELECT o.order_id, o.order_started, f.fill_id, f.shares_filled, f.fill_time
    FROM public.orders o JOIN public.order_fills f ON f.order_id = o.order_id
     AND o.symbol = 'ORCL';