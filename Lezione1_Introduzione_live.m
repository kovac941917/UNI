clear all
close all
clc

%% Definisco le costanti di progetto

f0=1e9;
lambda0=physconst('lightspeed')/f0;
f=500e6:25e6:1500e6;

%% Introduco il dipolo 
 d=dipole;
 d.Width=lambda0/20;
 d.Length=0.48*lambda0;
 show(d);

%% Valuto impedenza e coefficiente di riflessione
impedance(d,f);
hold on
plot([0.5,1.5],[50,50],linestyle='--',Color='b',linewidth=2)
plot([0.5,1.5],[0,0],linestyle='--',Color='r',linewidth=2)
plot([1,1],[-300,400],LineStyle='--',color='k',linewidth=2)

figure()
S=sparameters(d,f);
rfplot(S)

%% Visualizzo la qualità della mesh
meshconfig(d,'manual')
mesh(d,"MaxEdgeLength",lambda0/100)

%% Analisi di convergenza della mesh
f2=900e6:1e6:1000e6;
Meshmax=[lambda0/2,lambda0/4, lambda0/10, lambda0/50, lambda0/100,lambda0/200];
fmin_mesh=zeros(1,length(Meshmax));

for i=1:length(Meshmax)
    mesh(d,"MaxEdgeLength",Meshmax(i));
    S=sparameters(d,f2);
    S11_dB=20*log10(abs(S.Parameters));
    S11_min=min(S11_dB);
    fmin_mesh(i)=S.Frequencies(S11_dB==S11_min);
end

%% Valuto il pattern di radiazione
p=PatternPlotOptions("Transparency",0.5);
pattern(d,3*f0,PatternOptions=p,Type='realizedgain');

figure()
patternElevation(d,3*f0);
figure()
patternAzimuth(d,3*f0);



%% Valuto le correnti superficiali
figure()
current(d,3*f0);







