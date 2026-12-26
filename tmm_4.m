clear all
close all
clc

%% ================= PARTE A - STEP 1: PATCH DRIVEN =================
%% Definisco le costanti di progetto
c=physconst('LightSpeed');
Z0=50;
fN=2.6e9;                 % frequenza centrale
fL=0.85*fN;               % inizio banda, 2.21 GHz
fH=1.15*fN;               % fine banda, 2.99 GHz
lambda0=c/fN;
dimMax=0.3*lambda0;       % limite su L, W e H, circa 34.6 mm

fr1=2.95e9;               % risonanza voluta, vicina a fH
lambda1=c/fr1;
f=2.6e9:0.01e9:3.3e9;

%% Definisco il materiale (TMM 4)
epsr1=4.5;
tandelta1=0.0020;
h1=5e-3;
hMAX=0.3*c/(2*pi*fH*sqrt(epsr1))     % limite onde superficiali, lo supero per avere piu' banda
TMM4=dielectric('Name','TMM4','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);

%% Calcolo le dimensioni con le formule
W1=32e-3;                 % scelta a mano, sotto dimMax
epseff1=(epsr1+1)/2+((epsr1-1)/2)/sqrt(1+12*h1/W1);
DeltaL1=h1*0.412*(epseff1+0.3)*(W1/h1+0.264)/((epseff1-0.258)*(W1/h1+0.8));
L_an=lambda1/(4*sqrt(epseff1))-DeltaL1    % patch lambda/4, un solo bordo aperto

% Posizione del feed, misurata dal corto
k1=2*pi/lambda1;
G1=W1/(120*lambda1)*(1-(k1*h1)^2/24);
beta1=k1*sqrt(epseff1);
d_an=asin(sqrt(Z0*G1))/beta1              % viene sotto i 4 mm
d1=4e-3;                                  % uso 4 mm: piu' vicino al corto la mesh da' errore

%% Progetto la patch driven
Patch=pifa();
Patch.Length=L_an;
Patch.Width=W1;
Patch.Height=h1;
Patch.GroundPlaneLength=55e-3;
Patch.GroundPlaneWidth=55e-3;
Patch.ShortPinWidth=W1;                   % corto su tutto il lato
Patch.FeedOffset=[-L_an/2+d1,0];
Patch.Substrate=TMM4;
Patch.Conductor=metal('Copper');

figure()
show(Patch)

%% Imposto la mesh
figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)

%% Calcolo i parametri S con la L1 delle formule
S_an=sparameters(Patch,f,Z0);

%% Accorcio la patch per portare la risonanza a 2.95 GHz
% Se la risonanza e' troppo bassa diminuisco L1, se e' troppo alta la aumento
L1=9.81e-3;
Patch.Length=L1;
Patch.FeedOffset=[-L1/2+d1,0];

figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)
S1=sparameters(Patch,f,Z0);

%% Confronto i parametri S
figure()
rfplot(S_an)
hold on
rfplot(S1)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
legend('L1 delle formule','L1 = 9.81 mm')
title('Step 1 - patch driven')

figure()
smithplot(S1)

%% Leggo risonanza e banda
s11=rfparam(S1,1,1);
S11dB=20*log10(abs(s11));
[S11min,i]=min(S11dB)
f1=f(i)
Zin=Z0*(1+s11(i))/(1-s11(i))
banda=f(S11dB<=-10);
FBW=(max(banda)-min(banda))/f1

%% Visualizzo l'impedenza
figure()
Z=Z0*(1+s11)./(1-s11);
plot(f/1e9,real(Z))
hold on
plot(f/1e9,imag(Z))
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')

%% Visualizzo il diagramma di radiazione
figure()
pattern(Patch,f1,'Type','realizedgain')

%% Visualizzo le correnti
figure()
current(Patch,f1)

%% ================= PARTE B - STEP 2: PATCH STACKED =================
%% Definisco la schiuma tra le due patch
% ROHACELL 71 HF: la piu' rigida delle tre, sostiene meglio la patch superiore.
% Per provare le altre cambio epsr2: 31 HF = 1.05, 51 HF = 1.06
epsr2=1.07;
tandelta2=0.0002;
h2=6.8e-3;                % da confermare a catalogo
Htot=h1+h2;
Schiuma=dielectric('Name','Rohacell71HF','EpsilonR',epsr2,'LossTangent',tandelta2,'Thickness',h2);

%% Stimo la lunghezza della patch superiore con le formule
fr2=2.30e9;               % vicino al bordo basso della banda
W2=W1;                    % larga come la driven, hanno il corto in comune
epsrEq=Htot/(h1/epsr1+h2/epsr2);          % i due strati visti come uno solo
epseff2=(epsrEq+1)/2+((epsrEq-1)/2)/sqrt(1+12*Htot/W2);
DeltaL2=Htot*0.412*(epseff2+0.3)*(W2/Htot+0.264)/((epseff2-0.258)*(W2/Htot+0.8));
L2_an=c/(4*fr2*sqrt(epseff2))-DeltaL2     % non tiene conto dell'accoppiamento

%% Progetto lo stacked
% La driven e' quella dello step 1: stessa L1, stesso feed, stessa massa.
% Uso pcbStack, che accetta il TMM 4 e la schiuma veri su tutta la massa
Lgs=55e-3;
xc=-L1/2;                 % posizione del corto (una fila di via)
% MATLAB disegna ogni via come una striscia larga 2 volte il diametro: deve
% stare tutta dentro la patch, quindi bordo deve superare il diametro dei via
dvia=1e-3;
bordo=1.5e-3;
yv=(-14:4:14)'*1e-3;      % 8 via, uno ogni 4 mm (nessuno davanti al feed)
uno=ones(size(yv));
massa=antenna.Rectangle('Length',Lgs,'Width',Lgs);
inferiore=antenna.Rectangle('Length',L1+bordo,'Width',W1,'Center',[xc+(L1-bordo)/2,0]);

L2=16e-3;                 % patch superiore, scelta con lo studio qui sotto
superiore=antenna.Rectangle('Length',L2+bordo,'Width',W2,'Center',[xc+(L2-bordo)/2,0]);

% Strati dall'alto: 1 superiore, 2 schiuma, 3 inferiore, 4 TMM 4, 5 massa
Stacked=pcbStack();
Stacked.BoardShape=massa;
Stacked.BoardThickness=Htot;
Stacked.Layers={superiore,Schiuma,inferiore,TMM4,massa};
Stacked.FeedLocations=[xc+d1,0,3,5];      % il feed tocca solo la patch inferiore
Stacked.FeedDiameter=1.27e-3;
Stacked.ViaLocations=[xc*uno,yv,1*uno,3*uno; xc*uno,yv,3*uno,5*uno];
Stacked.ViaDiameter=dvia*ones(1,2*length(yv));
Stacked.Conductor=metal('Copper');

figure()
show(Stacked)
title('Step 2 - patch stacked')

%% Imposto la mesh dello stacked
figure()
mesh(Stacked,'MaxEdgeLength',lambda0/28)

%% Calcolo i parametri S dello stacked
fst=1.8e9:0.05e9:3.6e9;
Sst=sparameters(Stacked,fst,Z0);
s11s=rfparam(Sst,1,1);
S11s=20*log10(abs(s11s));
Zs=Z0*(1+s11s)./(1-s11s);

%% Confronto la driven da sola con lo stacked
figure()
plot(f/1e9,S11dB,'--b','LineWidth',1.5)
hold on
plot(fst/1e9,S11s,'k','LineWidth',2)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend('Step 1: driven da sola','Step 2: stacked')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Step 2 - effetto della patch superiore')

% La seconda risonanza si legge meglio qui: e' il picco di Rin in basso
figure()
plot(f/1e9,real(Z),'--b','LineWidth',1.5)
hold on
plot(fst/1e9,real(Zs),'k','LineWidth',2)
xline([fL fH]/1e9,'--k')
grid on
legend('Step 1: driven da sola','Step 2: stacked')
xlabel('Frequenza [GHz]')
ylabel('R_{in} [\Omega]')
title('Step 2 - le due risonanze')

figure()
smithplot(Sst)

%% Leggo la seconda risonanza
bassa=fst<=2.7e9;                         % cerco solo sotto la driven
fbassa=fst(bassa);
Rs=real(Zs(bassa));
[R2,i2]=max(Rs)
f2=fbassa(i2)                             % deve stare vicino a fL = 2.21 GHz

%% Visualizzo le correnti alla seconda risonanza
figure()
current(Stacked,f2)

%% Studio l'effetto di L2
% Piu' lunga e' la patch superiore, piu' bassa e' la seconda risonanza
L2v=[12 14 16 18]*1e-3;
f2L=zeros(size(L2v));
RL=zeros(length(fbassa),length(L2v));
figure()                                  % qui il ciclo disegna le mesh
for k=1:length(L2v)
    superiore=antenna.Rectangle('Length',L2v(k)+bordo,'Width',W2,'Center',[xc+(L2v(k)-bordo)/2,0]);
    Stacked.Layers={superiore,Schiuma,inferiore,TMM4,massa};
    mesh(Stacked,'MaxEdgeLength',lambda0/28);
    Sk=sparameters(Stacked,fbassa,Z0);
    sk=rfparam(Sk,1,1);
    RL(:,k)=real(Z0*(1+sk)./(1-sk));
    [Rmax,i2]=max(RL(:,k));
    f2L(k)=fbassa(i2);
end
f2L

figure()
plot(fbassa/1e9,RL,'LineWidth',1.5)
xline(fL/1e9,'--k')
grid on
legend('L2 = 12 mm','L2 = 14 mm','L2 = 16 mm','L2 = 18 mm')
xlabel('Frequenza [GHz]')
ylabel('R_{in} [\Omega]')
title('Step 2 - effetto di L2')

figure()
plot(L2v*1e3,f2L/1e9,'-o','LineWidth',1.5)
yline(fL/1e9,'--k')
grid on
xlabel('L_2 [mm]')
ylabel('Seconda risonanza [GHz]')
title('Step 2 - seconda risonanza al variare di L2')

%% Studio l'effetto di W2
% Con la patch superiore piu' stretta tengo solo i via che la toccano
W2v=[24 28 32]*1e-3;
f2W=zeros(size(W2v));
figure()                                  % qui il ciclo disegna le mesh
for k=1:length(W2v)
    superiore=antenna.Rectangle('Length',L2+bordo,'Width',W2v(k),'Center',[xc+(L2-bordo)/2,0]);
    yv2=yv(abs(yv)<W2v(k)/2-bordo);
    uno2=ones(size(yv2));
    Stacked.Layers={superiore,Schiuma,inferiore,TMM4,massa};
    Stacked.ViaLocations=[xc*uno2,yv2,1*uno2,3*uno2; xc*uno,yv,3*uno,5*uno];
    Stacked.ViaDiameter=dvia*ones(1,length(yv2)+length(yv));
    mesh(Stacked,'MaxEdgeLength',lambda0/28);
    Sk=sparameters(Stacked,fbassa,Z0);
    sk=rfparam(Sk,1,1);
    [Rmax,i2]=max(real(Z0*(1+sk)./(1-sk)));
    f2W(k)=fbassa(i2);
end
f2W

figure()
plot(W2v*1e3,f2W/1e9,'-o','LineWidth',1.5)
yline(fL/1e9,'--k')
grid on
xlabel('W_2 [mm]')
ylabel('Seconda risonanza [GHz]')
title('Step 2 - seconda risonanza al variare di W2')

%% Salvo i risultati
save('tmm_4.mat','L1','W1','h1','d1','f1','S11min','Zin','FBW','L2','W2','h2','epsr2', ...
    'fst','S11s','Zs','f2','R2','L2v','f2L','W2v','f2W')
