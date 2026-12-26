clear all
close all
clc

%% ================= PARTE A - PATCH DRIVEN DA SOLA =================
%% Definisco le costanti di progetto
c=physconst('LightSpeed');
Z0=50;
fN=2.6e9;                 % frequenza centrale
fL=0.85*fN;               % inizio banda, 2.21 GHz
fH=1.15*fN;               % fine banda, 2.99 GHz
lambda0=c/fN;
dimMax=0.3*lambda0        % limite su L, W e H, circa 34.6 mm
f=2.0e9:0.02e9:3.3e9;

%% Definisco i materiali
% Sotto: Rogers RT/duroid 5880
epsr1=2.20;
tandelta1=0.0009;
h1=4.5e-3;
Duroid=dielectric('Name','Duroid5880','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);

% Sopra: schiuma ROHACELL 31 HF
epsr2=1.05;
h2=8e-3;
Htot=h1+h2

%% Definisco le misure delle patch
W=34.5e-3;                % uguale per le due patch, hanno il corto in comune
L1=20.7e-3;               % patch inferiore (driven)
L2=16.5e-3;               % patch superiore
ds=14.2e-3;               % distanza del feed dal corto (da provare anche 10.6 mm)

%% Stimo le risonanze con le formule
% Patch lambda/4, un solo bordo aperto. Non c'e' l'accoppiamento tra le patch
epseff1=(epsr1+1)/2+((epsr1-1)/2)/sqrt(1+12*h1/W);
DeltaL1=h1*0.412*(epseff1+0.3)*(W/h1+0.264)/((epseff1-0.258)*(W/h1+0.8));
f1_an=c/(4*sqrt(epseff1)*(L1+DeltaL1))

epsrEq=Htot/(h1/epsr1+h2/epsr2);          % i due strati visti come uno solo
epseff2=(epsrEq+1)/2+((epsrEq-1)/2)/sqrt(1+12*Htot/W);
DeltaL2=Htot*0.412*(epseff2+0.3)*(W/Htot+0.264)/((epseff2-0.258)*(W/Htot+0.8));
f2_an=c/(4*sqrt(epseff2)*(L2+DeltaL2))

%% Progetto la patch driven
Patch=pifa();
Patch.Length=L1;
Patch.Width=W;
Patch.Height=h1;
Patch.GroundPlaneLength=55e-3;
Patch.GroundPlaneWidth=55e-3;
Patch.ShortPinWidth=W;                    % corto su tutto il lato
Patch.FeedOffset=[-L1/2+ds,0];
Patch.Substrate=Duroid;
Patch.Conductor=metal('Copper');

figure()
show(Patch)

%% Imposto la mesh
figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)

%% Calcolo i parametri S
S1=sparameters(Patch,f,Z0);

figure()
rfplot(S1)
hold on
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
title('Patch driven da sola')

figure()
smithplot(S1)

%% Leggo la risonanza
s11=rfparam(S1,1,1);
S11dB=20*log10(abs(s11));
[S11min,i]=min(S11dB)
f1=f(i)
Zin=Z0*(1+s11(i))/(1-s11(i))

%% Visualizzo l'impedenza
Z=Z0*(1+s11)./(1-s11);
figure()
plot(f/1e9,real(Z))
hold on
plot(f/1e9,imag(Z))
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')

%% Visualizzo il diagramma di radiazione e le correnti
figure()
pattern(Patch,f1,'Type','realizedgain')

figure()
current(Patch,f1)

%% ================= PARTE B - PATCH STACKED =================
%% Scelgo massa, feed e mesh
% customAntenna accetta solo i materiali del catalogo MATLAB, e il Duroid 5880
% non c'e'. Uso il Teflon (epsr = 2.1), che e' il piu' vicino a 2.2.
% Al posto della schiuma metto aria (epsr = 1 invece di 1.05)
Lgs=50.3e-3;              % massa
Wgs=36e-3;
wf=2e-3;                  % larghezza della striscia del feed
lato=2.3e-3;              % lato massimo della mesh

%% Progetto lo stacked
% Il corto e' in x=0. Le pareti verticali sono rettangoli ruotati di 90 gradi
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2/2 0 0]);
inferiore=shape.Rectangle('Length',L1,'Width',W);
[~]=translate(inferiore,[L1/2 0 h1]);
superiore=shape.Rectangle('Length',L2,'Width',W);
[~]=translate(superiore,[L2/2 0 Htot]);
corto1=shape.Rectangle('Length',h1,'Width',W);        % dalla massa alla patch inferiore
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
corto2=shape.Rectangle('Length',h2,'Width',W);        % dalla patch inferiore alla superiore
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 h1+h2/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2/2 0 Htot/2]);
blocco=shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','Teflon');
[~]=translate(blocco,[L1/2 0 h1/2]);

metallo=massa+inferiore+superiore+corto1+corto2;
Stacked=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Stacked,[ds 0 0],1,'FeedShape',feed);

figure()
show(Stacked)
title('Patch stacked')

%% Imposto la mesh dello stacked
figure()
mesh(Stacked,'MaxEdgeLength',lato)

%% Calcolo i parametri S dello stacked
fst=sort([2.0e9:0.05e9:3.2e9,fL,fH]);
Sst=sparameters(Stacked,fst,Z0);
s11s=rfparam(Sst,1,1);
S11s=20*log10(abs(s11s));

%% Progetto la sola patch inferiore
% Stessa antenna di prima, senza patch superiore e senza corto2
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2/2 0 0]);
inferiore=shape.Rectangle('Length',L1,'Width',W);
[~]=translate(inferiore,[L1/2 0 h1]);
corto1=shape.Rectangle('Length',h1,'Width',W);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2/2 0 Htot/2]);
blocco=shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','Teflon');
[~]=translate(blocco,[L1/2 0 h1/2]);

metallo=massa+inferiore+corto1;
Sola1=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Sola1,[ds 0 0],1,'FeedShape',feed);

figure()
show(Sola1)
title('Sola patch inferiore')

figure()
mesh(Sola1,'MaxEdgeLength',lato)

%% Progetto la sola patch superiore
% Tolgo la patch inferiore e prolungo il feed fino alla patch superiore
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2/2 0 0]);
superiore=shape.Rectangle('Length',L2,'Width',W);
[~]=translate(superiore,[L2/2 0 Htot]);
corto1=shape.Rectangle('Length',h1,'Width',W);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
corto2=shape.Rectangle('Length',h2,'Width',W);
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 h1+h2/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
prolunga=shape.Rectangle('Length',h2,'Width',wf);
[~]=rotateY(prolunga,90);
[~]=translate(prolunga,[ds 0 h1+h2/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2/2 0 Htot/2]);
blocco=shape.Box('Length',L1,'Width',W,'Height',h1,'Dielectric','Teflon');
[~]=translate(blocco,[L1/2 0 h1/2]);

metallo=massa+superiore+corto1+corto2+prolunga;
Sola2=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Sola2,[ds 0 0],1,'FeedShape',feed);

figure()
show(Sola2)
title('Sola patch superiore')

figure()
mesh(Sola2,'MaxEdgeLength',lato)

%% Calcolo i parametri S delle due patch da sole
fsola=2.0e9:0.1e9:3.2e9;
Ssola1=sparameters(Sola1,fsola,Z0);
Ssola2=sparameters(Sola2,fsola,Z0);
S11sola1=20*log10(abs(rfparam(Ssola1,1,1)));
S11sola2=20*log10(abs(rfparam(Ssola2,1,1)));

%% Confronto lo stacked con le risonanze singole
figure()
plot(fst/fN,S11s,'k','LineWidth',2)
hold on
plot(fsola/fN,S11sola1,'--b','LineWidth',1.5)
plot(fsola/fN,S11sola2,'--r','LineWidth',1.5)
yline(-10,':k')
xline([0.85 1.15],'-k')
grid on
ylim([-35 0])
legend('Stacked','Sola patch inferiore','Sola patch superiore','Location','southeast')
xlabel('Frequenza normalizzata f/f_N')
ylabel('|S_{11}| [dB]')
title('Stacked e risonanze singole')

% Con alcune mesh MATLAB ignora il dielettrico senza avvisare. Controllo la curva
% blu: il minimo deve essere vicino a f1. Se sta sopra 3 GHz cambio lato e rilancio

%% Calcolo il guadagno realizzato verso l'alto
Gs=zeros(size(fst));
for k=1:length(fst)
    Gs(k)=pattern(Stacked,fst(k),0,90,'Type','realizedgain');
end

figure()
plot(fst/1e9,Gs)
hold on
yline(3,'--r')
xline([fL fH]/1e9,'--k')
grid on
xlabel('Frequenza [GHz]')
ylabel('Guadagno realizzato [dBi]')
title('Guadagno realizzato')

%% Verifico le specifiche
inBanda=fst>=fL & fst<=fH;
S11max=max(S11s(inBanda))                          % deve essere <= -10 dB
Gmedio=10*log10(mean(10.^(Gs(inBanda)/10)))        % deve essere >= 3 dBi
bandas=fst(S11s<=-10);
FBWs=(max(bandas)-min(bandas))/fN                  % deve essere >= 0.30

%% Visualizzo l'impedenza e la carta di Smith
Zs=Z0*(1+s11s)./(1-s11s);
figure()
plot(fst/1e9,real(Zs))
hold on
plot(fst/1e9,imag(Zs))
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')

figure()
smithplot(Sst)

%% Visualizzo il diagramma di radiazione
figure()
pattern(Stacked,fN,'Type','realizedgain')

figure()
patternElevation(Stacked,fN,0)            % piano E

figure()
patternElevation(Stacked,fN,90)           % piano H

%% Salvo i risultati
save('duroid_rohacell.mat','L1','L2','W','h1','h2','ds','Lgs','Wgs','f1_an','f2_an', ...
    'f1','S11min','Zin','fst','S11s','Gs','S11max','Gmedio','FBWs','fsola','S11sola1','S11sola2')
