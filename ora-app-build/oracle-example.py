import time
import random
from time import sleep
from sqlalchemy import create_engine, text                  # type: ignore
from sqlalchemy.exc import OperationalError, DatabaseError  # type: ignore
from sqlalchemy.pool import QueuePool                       # type: ignore

# WARNING: demo-only credentials — do NOT use in production
# Oracle connection string format: 'oracle+cx_oracle://app_user:@localhost:1521/?service_name=service'
DATABASE_URL = "oracle+cx_oracle://app_user:apppass@orafree:1521/?service_name=freepdb1"

# Create SQLAlchemy engine with connection pooling
engine = create_engine(
    DATABASE_URL,
    poolclass=QueuePool,
    pool_size=10,           # Adjust pool size as needed
    max_overflow=5,         # Extra connections beyond pool_size
    pool_timeout=30,        # Seconds to wait for a connection
    pool_recycle=1800       # Recycle connections after 30 minutes
)

def run_transaction_with_retries(sql1, sql2, params1=None, params2=None, max_retries=3):
    attempt = 0
    while attempt < max_retries:
        try:
            with engine.begin() as conn:  # Transaction scope
                # Get the next sequence value — this is the ID the trigger will assign
                result = conn.execute(text("SELECT APP_USER.order_seq.NEXTVAL FROM dual"), {})
                next_id = result.scalar()
                params1['order_id'] = next_id
                conn.execute(text(sql1), params1 or {})
                params2['order_id'] = next_id
                conn.execute(text(sql2), params2 or {})
            print("Transaction committed successfully.")
            return
        except DatabaseError as e:
            # ORA-08177: can't serialize access for this transaction (serialization failure)
            if hasattr(e.orig, 'args') and 'ORA-08177' in str(e.orig.args):
                attempt += 1
                sleep_time = (2 ** attempt) * 0.1 + random.uniform(0, 0.1)
                print(f"Serialization failure, retrying in {sleep_time:.2f} seconds (attempt {attempt})")
                time.sleep(sleep_time)
            else:
                raise  # Not a retryable error
    raise RuntimeError(f"Transaction did not succeed after {max_retries} retries.")

# Example usage
if __name__ == "__main__":
    sql_orders = """
    INSERT INTO orders (order_id, account_id, symbol, order_started, total_shares_purchased, total_cost_of_order)
        VALUES (:order_id, 1,'ORCL',systimestamp,:total,:cost)
"""
    sql_order_fills = """
    INSERT INTO order_fills
    (order_id, account_id, symbol, fill_time, shares_filled, total_cost_of_fill, price_at_time_of_fill)
        VALUES (:order_id, 1,'ORCL',sysdate,:total,:cost,:price)
"""
    while True:
        params_orders = {"total": 100, "cost": 238.56}
        params_order_fills = {"total": 100, "cost": 238.56, "price": 2.34}
        run_transaction_with_retries(sql_orders, sql_order_fills, params_orders, params_order_fills)
        sleep(1)