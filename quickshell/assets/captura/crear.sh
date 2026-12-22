#!/bin/sh
# Lomita donde aterriza la captura (ShotMenu.qml): un trozo de pradera.jpg con forma de loma y borde de hierba.
cd "$(dirname "$0")" && ffmpeg -loglevel error -y -i ../pradera/pradera.jpg -vf "crop=1090:349:545:720,scale=760:243,format=rgba,geq=r='r(X,Y)*(1.12-0.55*Y/H)':g='g(X,Y)*(1.12-0.45*Y/H)':b='b(X,Y)*(1.12-0.35*Y/H)':a='255*clip((Y-(20+196*pow(abs(X-380)/380,2.2))+9*pow(0.5+0.5*sin(X*2.1+4*sin(X*0.31)),2)*(0.4+0.6*abs(sin(X*0.173+2*sin(X*0.057)))))/1.6,0,1)'" lomita.png
