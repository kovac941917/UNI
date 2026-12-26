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
h1=3.5e-3;
Duroid=dielectric('Name','Duroid5880','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);

% Sopra: schiuma ROHACELL 31 HF
epsr2=1.05;
h2=8e-3;
Htot=h1+h2

%% Definisco le misure delle patch
W=34e-3;                  % uguale per le due patch, hanno il corto in comune
L1=20.3e-3;               % patch inferiore (driven)
L2=16e-3;                 % patch superiore
ds=12.2e-3;               % distanza del feed dal corto
Lgs=55e-3;                % massa, quadrata (i materiali coprono tutta la massa)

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
Patch.GroundPlaneLength=Lgs;
Patch.GroundPlaneWidth=Lgs;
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
%% Definisco i due strati
% Uso pcbStack: accetta il Duroid e la schiuma veri e li mette su tutta la massa
Sotto=dielectric('Name','Duroid5880','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);
Sopra=dielectric('Name','Rohacell31HF','EpsilonR',epsr2,'LossTangent',0.0002,'Thickness',h2);

%% Definisco i metalli
% Il corto e' una fila di via in x=xc. MATLAB disegna ogni via come una striscia
% larga 2 volte il diametro: bordo deve superare il diametro dei via
xc=-L1/2;
dvia=1e-3;
bordo=1.5e-3;
massa=antenna.Rectangle('Length',Lgs,'Width',Lgs);
inferiore=antenna.Rectangle('Length',L1+bordo,'Width',W,'Center',[xc+(L1-bordo)/2,0]);
superiore=antenna.Rectangle('Length',L2+bordo,'Width',W,'Center',[xc+(L2-bordo)/2,0]);
yv=(-14:4:14)'*1e-3;      % 8 via, uno ogni 4 mm (nessuno davanti al feed)
uno=ones(size(yv));

%% Progetto lo stacked
% Strati dall'alto: 1 superiore, 2 schiuma, 3 inferiore, 4 Duroid, 5 massa
Stacked=pcbStack();
Stacked.BoardShape=massa;
Stacked.BoardThickness=Htot;
Stacked.Layers={superiore,Sopra,inferiore,Sotto,massa};
Stacked.FeedLocations=[xc+ds,0,3,5];      % il feed tocca solo la patch inferiore
Stacked.FeedDiameter=1.27e-3;
Stacked.ViaLocations=[xc*uno,yv,1*uno,3*uno; xc*uno,yv,3*uno,5*uno];
Stacked.ViaDiameter=dvia*ones(1,2*length(yv));
Stacked.Conductor=metal('Copper');

figure()
show(Stacked)
title('Patch stacked')

%% Imposto la mesh dello stacked
% Se e' troppo lento uso 5 mm. Alla fine rilancio con 3.5 mm: se la curva
% non cambia il risultato e' affidabile
figure()
mesh(Stacked,'MaxEdgeLength',4e-3)

%% Calcolo i parametri S dello stacked
fst=sort([1.8e9:0.05e9:3.4e9,2.32e9,fL,fH]);
Sst=sparameters(Stacked,fst,Z0);
s11s=rfparam(Sst,1,1);
S11s=20*log10(abs(s11s));

%% Confronto con il grafico che voglio ottenere
fFoto=[2.20 2.32 2.60 2.90 3.02];         % punti letti dalla foto
S11foto=[-10.12 -23.00 -10.31 -33.94 -10.49];
figure()
plot(fst/1e9,S11s,'k','LineWidth',2)
hold on
plot(fFoto,S11foto,'or','LineWidth',1.5)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
ylim([-35 0])
legend('Stacked','Punti della foto','Location','southeast')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Stacked e grafico voluto')

%% Progetto la sola patch superiore
% La sola patch inferiore e' quella della parte A.
% I due strati li sostituisco con uno solo, di permittivita' equivalente
Strato=dielectric('Name','Equivalente','EpsilonR',epsrEq,'LossTangent',0.0004,'Thickness',Htot);
Sola2=pifa();
Sola2.Length=L2;
Sola2.Width=W;
Sola2.Height=Htot;
Sola2.GroundPlaneLength=Lgs;
Sola2.GroundPlaneWidth=Lgs;
Sola2.ShortPinWidth=W;
Sola2.FeedOffset=[-L2/2+ds,0];
Sola2.Substrate=Strato;
Sola2.Conductor=metal('Copper');

figure()
mesh(Sola2,'MaxEdgeLength',lambda0/28)
S2=sparameters(Sola2,f,Z0);
S11sola2=20*log10(abs(rfparam(S2,1,1)));

%% Confronto lo stacked con le risonanze singole
figure()
plot(fst/fN,S11s,'k','LineWidth',2)
hold on
plot(f/fN,S11dB,'--b','LineWidth',1.5)
plot(f/fN,S11sola2,'--r','LineWidth',1.5)
yline(-10,':k')
xline([0.85 1.15],'-k')
grid on
ylim([-35 0])
legend('Stacked','Sola patch inferiore','Sola patch superiore','Location','southeast')
xlabel('Frequenza normalizzata f/f_N')
ylabel('|S_{11}| [dB]')
title('Stacked e risonanze singole')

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
save('duroid_rohacell.mat','L1','L2','W','h1','h2','ds','Lgs','f1_an','f2_an','f1','S11min', ...
    'Zin','f','S11dB','S11sola2','fst','S11s','Gs','S11max','Gmedio','FBWs')
