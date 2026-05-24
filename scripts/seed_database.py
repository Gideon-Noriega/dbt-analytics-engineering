#!/usr/bin/env python3
import os, random, uuid, json
from datetime import datetime, timedelta
try:
    import psycopg2
except ImportError:
    os.system("pip install psycopg2-binary")
    import psycopg2

def get_conn():
    return psycopg2.connect(host=os.getenv("DBT_HOST","localhost"),port=os.getenv("DBT_PORT","5432"),user=os.getenv("DBT_USER","dbt_user"),password=os.getenv("DBT_PASSWORD","dbt_password"),dbname=os.getenv("DBT_DBNAME","saas_analytics"))

def main():
    print("Seeding database...")
    conn = get_conn()
    cur = conn.cursor()
    companies=["Acme Corp","TechStart","DataFlow","CloudNine","InnovateCo","ScaleUp"]
    plans=["plan_free","plan_starter","plan_pro","plan_enterprise"]
    for i in range(200):
        uid=f"usr_{uuid.uuid4().hex[:12]}"
        created=datetime(2022,1,1)+timedelta(days=random.randint(0,800))
        cur.execute("INSERT INTO raw_users (user_id,email,company_name,company_size,plan_tier,country_code,created_at,updated_at,is_active) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s) ON CONFLICT DO NOTHING",
            (uid,f"user{i}@company.com",random.choice(companies),random.choice(["1-10","11-50","51+"]),random.choice(["free","starter","pro","Enterprise"]),random.choice(["US","GB","DE","JP"]),created,created,random.random()>0.15))
    conn.commit()
    print("  200 users created")
    for i in range(170):
        sid=f"sub_{uuid.uuid4().hex[:12]}"
        started=datetime(2022,1,1)+timedelta(days=random.randint(0,800))
        status=random.choice(["active","active","canceled","trialing"])
        canceled=started+timedelta(days=random.randint(30,365)) if status=="canceled" else None
        cur.execute("INSERT INTO raw_subscriptions (subscription_id,user_id,plan_id,status,started_at,canceled_at,current_period_start,current_period_end,created_at,updated_at) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s) ON CONFLICT DO NOTHING",
            (sid,f"usr_{uuid.uuid4().hex[:12]}",random.choice(plans),status,started,canceled,datetime.now()-timedelta(days=random.randint(0,28)),datetime.now()+timedelta(days=random.randint(1,30)),started,datetime.now()))
    conn.commit()
    print("  170 subscriptions created")
    prices={"plan_free":0,"plan_starter":2900,"plan_pro":9900,"plan_enterprise":29900}
    for i in range(800):
        pid=f"pay_{uuid.uuid4().hex[:12]}"
        pay_date=datetime(2022,1,1)+timedelta(days=random.randint(0,800))
        status=random.choices(["succeeded","failed","refunded"],weights=[90,7,3])[0]
        amt=random.choice([2900,9900,29900])
        cur.execute("INSERT INTO raw_payments (payment_id,subscription_id,user_id,amount_cents,currency,status,payment_method,created_at) VALUES (%s,%s,%s,%s,%s,%s,%s,%s) ON CONFLICT DO NOTHING",
            (pid,f"sub_{uuid.uuid4().hex[:12]}",f"usr_{uuid.uuid4().hex[:12]}",amt,"usd",status,random.choice(["card","bank_transfer"]),pay_date))
    conn.commit()
    print("  800 payments created")
    features=["dashboard","reports","api_explorer","settings","billing","export"]
    for i in range(5000):
        eid=f"evt_{uuid.uuid4().hex[:16]}"
        etime=datetime.now()-timedelta(hours=random.randint(0,720))
        etype=random.choice(["page_view","click","feature_use","login","error"])
        props={"page_url":"/app/dashboard","device_type":random.choice(["desktop","mobile"]),"session_id":f"sess_{uuid.uuid4().hex[:8]}"}
        if etype=="feature_use":props["feature_name"]=random.choice(features)
        cur.execute("INSERT INTO raw_events (event_id,user_id,event_type,event_timestamp,properties,received_at) VALUES (%s,%s,%s,%s,%s,%s) ON CONFLICT DO NOTHING",
            (eid,f"usr_{uuid.uuid4().hex[:12]}",etype,etime,json.dumps(props),etime))
    conn.commit()
    cur.close()
    conn.close()
    print("  5000 events created")
    print("\nDone!")

if __name__=="__main__":main()
