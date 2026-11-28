import os
import pymysql
from dotenv import load_dotenv


load_dotenv(os.path.join(os.path.dirname(__file__), ".env"))


def get_conn():
    return pymysql.connect(
        host=os.getenv("DB_HOST", "localhost"),
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD", "123"),
        database=os.getenv("DB_NAME", "DuolingoDB"),
        charset="utf8mb4",                       # Vietnamese text
        cursorclass=pymysql.cursors.DictCursor,  #
        autocommit=True,                         # procs handle their own transactions
    )
def call_proc(name, args=()):
    #Run a procedure, Returns (rows, None) or (None, error message).
    conn = None
    try:
        conn = get_conn()
        cursor = conn.cursor()
        cursor.callproc(name, args)
        return cursor.fetchall(), None
    except pymysql.MySQLError as e:
        # e.args = (error number, message) else the message is what SIGNAL wrote
        return None, e.args[1] if len(e.args) > 1 else str(e)
    finally:
        if conn:
            conn.close()

def query(sql, params=()):
    #Run a plain SELECT, Returns (rows, None) or (None, error message).
    conn = None
    try:
        conn = get_conn()
        cursor = conn.cursor()
        cursor.execute(sql, params)
        return cursor.fetchall(), None
    except pymysql.MySQLError as e:
        return None, e.args[1] if len(e.args) > 1 else str(e)
    finally:
        if conn:
            conn.close()
        
        
        

