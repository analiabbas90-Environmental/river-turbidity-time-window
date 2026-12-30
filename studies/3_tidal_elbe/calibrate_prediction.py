"""Freeze the prediction line for the tidal Elbe from the three finished systems.
rise (%) at gap k = a_k + b_k * (rms k-day log change / no-gap model error). Stations only.
Usage: python calibrate_prediction.py <dl_compare_stations.csv> <prediction_line_frozen.csv>"""
import sys
import pandas as pd, numpy as np
z=pd.read_csv(sys.argv[1])
s=z[z.station!='ALL']; out=[]
for k in range(1,6):
    q=s[s.k==k]; x=q.rms_to_error; y=q.rise
    b,a=np.polyfit(x,y,1); sd=np.std(y-(a+b*x),ddof=2); e=[]
    for g in q.system.unique():
        t=q[q.system!=g]; h=q[q.system==g]; B,A=np.polyfit(t.rms_to_error,t.rise,1)
        e.append((g,round(float(np.sqrt(((h.rise-A-B*h.rms_to_error)**2).mean())),1),round(float((h.rise-A-B*h.rms_to_error).mean()),1)))
    r=z[(z.k==k)&(z.station=='ALL')]
    out.append((k,len(q),a,b,sd,q.rms_to_error.rank().corr(q.rise.rank()),(10-a)/b))
    print(k,'LOSO rmse,bias',e,'| systems:',[(m.system,round(m.rms_to_error,2),round(m.rise,1),'pred',round(a+b*m.rms_to_error,1)) for m in r.itertuples()])
o=pd.DataFrame(out,columns='k n a b resid_sd rho ratio_at_10pct'.split());print(o.round(2))
o.to_csv(sys.argv[2],index=False)
print(s[s.k==2][['system','station','rms','RMSE0','rms_to_error','rise']].round(2).to_string())
