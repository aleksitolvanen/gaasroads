"""Bloom and film curve: linear HDR -> 8-bit sRGB"""
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
def bloom(a,amt=.10,sizes=(2,6,18,50,130),w=(.3,.25,.2,.15,.10),thr=0.):
    h=a.shape[0]; out=np.zeros_like(a); b=np.maximum(a-thr,0)
    for s,k in zip(sizes,w):
        s=s*h/1440; f=max(1,int(s//3)); H,W=(a.shape[0]//f)*f,(a.shape[1]//f)*f
        m=np.pad(b,((0,-a.shape[0]%f),(0,-a.shape[1]%f),(0,0)),mode='edge') if f>1 else b
        if f>1: m=m.reshape(m.shape[0]//f,f,m.shape[1]//f,f,3).mean((1,3))
        m=np.stack([gaussian_filter(m[...,c],s/f,mode='nearest') for c in range(3)],-1)
        if f>1: m=np.stack([zoom(m[...,c],f,order=1,grid_mode=True,mode='nearest')[:a.shape[0],:a.shape[1]] for c in range(3)],-1)
        out+=k*m
    return a*(1-amt)+amt*out
def curve(x,exposure=1.,desat=.35,toe=1.0):
    """Filmic per-channel curve with highlights that run to white instead of clipping to a hue"""
    x=np.maximum(x*exposure,0); L=(x@np.array([.2126,.7152,.0722]))[...,None]
    k=np.clip(L/(L+2.2),0,1)*desat*2; x=x*(1-np.clip(k,0,.85))+L*np.clip(k,0,.85)
    if toe!=1.0: x=np.where(x<.18,.18*(x/.18)**toe,x)
    y=(x*(2.51*x+.03))/(x*(2.43*x+.59)+.14)
    return np.clip(y,0,1)
def srgb(y): return np.where(y<=.0031308,12.92*y,1.055*np.maximum(y,1e-9)**(1/2.4)-.055)
def lin(s): return np.where(s<=.04045,s/12.92,((s+.055)/1.055)**2.4)
def save(y,path,seed=0):
    r=np.random.default_rng(seed); s=srgb(y)*255; s=s+r.random(s.shape[:2])[...,None]-.5
    Image.fromarray(np.clip(np.round(s),0,255).astype('u1')).save(path)
