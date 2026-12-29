import pandas as pd
import numpy as np 
import matplotlib.pyplot as plt
import seaborn as sns
import os 
from getpass import getpass
from urllib.parse import quote_plus
from sqlalchemy import create_engine, text

user = "root"
password = quote_plus(getpass("MySQL password: "))
host = "127.0.0.1"
port = 3306
database = "e-commerce" 

engine = create_engine(f"mysql+pymysql://{user}:{password}@{host}:{port}/{database}",
    pool_pre_ping=True,  

with engine.connect() as conn:
    print(conn.execute(text("SELECT VERSION()")).scalar())

df = pd.read_sql("SELECT 1 AS ok;", engine)
df.to_sql("test_table", con=engine, if_exists="replace", index=False)
data_folder = 'data'
for file in os.listdir(data_folder):
    df = pd.read_csv(os.path.join(data_folder,file))
    table_name = file.replace('.csv','')
    print(df.head())

data_folder = 'data'
for file in os.listdir(data_folder):
    df = pd.read_csv(os.path.join(data_folder,file))
    table_name = file.replace('.csv','')
    df.to_sql(table_name,engine,if_exists = 'replace', index = False)
    print(f'{table_name} is successfully ingested')    