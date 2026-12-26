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
% customAntenna: il TMM 4 sta solo sotto la patch inferiore e L1 < L2.
% In questa geometria L1 = 9.81 mm risuonerebbe sopra 3.3 GHz, quindi L1 e
% il feed sono diversi da quelli dello step 1
%% Definisco i materiali dello stacked
% Sotto: TMM 4 (nel catalogo MATLAB ha epsr = 4.7)
% Sopra: ROHACELL 71 HF, epsr = 1.07. Nel modello metto aria, perche' con la
% schiuma MATLAB dava |S11| > 0 dB
epsr2=1.07;
h2=7.4e-3;                % da confermare a catalogo
Htot=h1+h2;

%% Stimo la lunghezza della patch superiore con le formule
fr2=2.30e9;               % vicino al bordo basso della banda
Ws=34e-3;                 % larghezza delle patch
epsrEq=Htot/(h1/epsr1+h2/epsr2);          % i due strati visti come uno solo
epseff2=(epsrEq+1)/2+((epsrEq-1)/2)/sqrt(1+12*Htot/Ws);
DeltaL2=Htot*0.412*(epseff2+0.3)*(Ws/Htot+0.264)/((epseff2-0.258)*(Ws/Htot+0.8));
L2_an=c/(4*fr2*sqrt(epseff2))-DeltaL2     % non tiene conto dell'accoppiamento

%% Scelgo le misure
L1s=15.1e-3;              % patch inferiore (driven)
L2=18.3e-3;               % patch superiore (parasitic)
W2=34e-3;
ds=9e-3;                  % feed dal corto, tocca solo la patch inferiore
wf=2e-3;                  % larghezza della striscia del feed
Lgs=50.3e-3;              % massa
Wgs=36e-3;
lato=2.3e-3;              % lato massimo della mesh

%% Progetto lo stacked
% Il corto e' in x=0. Le pareti verticali sono rettangoli ruotati di 90 gradi
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2/2 0 0]);
inferiore=shape.Rectangle('Length',L1s,'Width',Ws);
[~]=translate(inferiore,[L1s/2 0 h1]);
superiore=shape.Rectangle('Length',L2,'Width',W2);
[~]=translate(superiore,[L2/2 0 Htot]);
corto1=shape.Rectangle('Length',h1,'Width',Ws);        % dalla massa alla patch inferiore
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
corto2=shape.Rectangle('Length',h2,'Width',W2);        % dalla patch inferiore alla superiore
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 h1+h2/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2/2 0 Htot/2]);
blocco=shape.Box('Length',L1s,'Width',Ws,'Height',h1,'Dielectric','TMM4');   % solo sotto la driven
[~]=translate(blocco,[L1s/2 0 h1/2]);
metallo=massa+inferiore+superiore+corto1+corto2;
Stacked=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Stacked,[ds 0 0],1,'FeedShape',feed);

figure()
show(Stacked)
title('Step 2 - patch stacked')

%% Imposto la mesh dello stacked
figure()
mesh(Stacked,'MaxEdgeLength',lato)

% Deve venire circa 4e-6 ohm. Se e' sotto 1e-6 MATLAB sta ignorando il TMM 4:
% cambio il lato della mesh (2.4, 2.5, 2.7 mm) e rilancio
R_stacked=real(impedance(Stacked,0.1e9))

%% Calcolo i parametri S dello stacked
fst=sort([2.0e9:0.05e9:3.2e9,fL,fH]);
Sst=sparameters(Stacked,fst,Z0);
s11s=rfparam(Sst,1,1);
S11s=20*log10(abs(s11s(:)))';
Zs=Z0*(1+s11s(:))./(1-s11s(:));

%% Trovo le frequenze di risonanza
% Sono i minimi di |S11|: punti piu' bassi dei due vicini e sotto -10 dB
k=find(S11s(2:end-1)<S11s(1:end-2) & S11s(2:end-1)<=S11s(3:end) & S11s(2:end-1)<-10)+1;
f_ris=fst(k)/1e9          % [GHz]

%% Progetto la driven da sola
% Stessa antenna senza la patch superiore, per vedere cosa cambia
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2/2 0 0]);
inferiore=shape.Rectangle('Length',L1s,'Width',Ws);
[~]=translate(inferiore,[L1s/2 0 h1]);
corto1=shape.Rectangle('Length',h1,'Width',Ws);        % dalla massa alla patch inferiore
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2/2 0 Htot/2]);
blocco=shape.Box('Length',L1s,'Width',Ws,'Height',h1,'Dielectric','TMM4');   % solo sotto la driven
[~]=translate(blocco,[L1s/2 0 h1/2]);
metallo=massa+inferiore+corto1;
Sola=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Sola,[ds 0 0],1,'FeedShape',feed);

figure()
mesh(Sola,'MaxEdgeLength',lato)
Ssola=sparameters(Sola,fst,Z0);
S11sola=20*log10(abs(rfparam(Ssola,1,1)));

%% Grafico delle risonanze di driven + parasitic
figure()
plot(fst/1e9,S11sola,'--b','LineWidth',1.5)
hold on
plot(fst/1e9,S11s,'k','LineWidth',2)
plot(f_ris,S11s(k),'or','LineWidth',2)
for n=1:length(k)
    text(f_ris(n),S11s(k(n))-1.5,sprintf('%.2f GHz',f_ris(n)),'HorizontalAlignment','center')
end
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
ylim([-40 0])
legend('Driven da sola','Driven + parasitic')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Step 2 - risonanze di driven + parasitic')

figure()
plot(fst/1e9,real(Zs),fst/1e9,imag(Zs),'LineWidth',1.5)
xline([fL fH]/1e9,'--k')
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')
title('Step 2 - impedenza di driven + parasitic')

figure()
smithplot(Sst)

%% Visualizzo le correnti alle risonanze
for n=1:length(k)
    figure()
    current(Stacked,fst(k(n)))
end

%% Studio l'effetto di L2
% Piu' lunga e' la patch superiore, piu' bassa e' la prima risonanza
L2v=[16.5 17 18.3 20]*1e-3;               % sempre maggiore di L1
S11L=zeros(length(fst),length(L2v));
figure()                                  % qui il ciclo disegna le mesh
for m=1:length(L2v)
    massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
    [~]=translate(massa,[L2v(m)/2 0 0]);
    inferiore=shape.Rectangle('Length',L1s,'Width',Ws);
    [~]=translate(inferiore,[L1s/2 0 h1]);
    superiore=shape.Rectangle('Length',L2v(m),'Width',W2);
    [~]=translate(superiore,[L2v(m)/2 0 Htot]);
    corto1=shape.Rectangle('Length',h1,'Width',Ws);        % dalla massa alla patch inferiore
    [~]=rotateY(corto1,90);
    [~]=translate(corto1,[0 0 h1/2]);
    corto2=shape.Rectangle('Length',h2,'Width',W2);        % dalla patch inferiore alla superiore
    [~]=rotateY(corto2,90);
    [~]=translate(corto2,[0 0 h1+h2/2]);
    feed=shape.Rectangle('Length',h1,'Width',wf);
    [~]=rotateY(feed,90);
    [~]=translate(feed,[ds 0 h1/2]);
    aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
    [~]=translate(aria,[L2v(m)/2 0 Htot/2]);
    blocco=shape.Box('Length',L1s,'Width',Ws,'Height',h1,'Dielectric','TMM4');   % solo sotto la driven
    [~]=translate(blocco,[L1s/2 0 h1/2]);
    metallo=massa+inferiore+superiore+corto1+corto2;
    Prova=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
    [~]=createFeed(Prova,[ds 0 0],1,'FeedShape',feed);
    mesh(Prova,'MaxEdgeLength',lato);
    Sk=sparameters(Prova,fst,Z0);
    S11L(:,m)=20*log10(abs(rfparam(Sk,1,1)));
end

figure()
plot(fst/1e9,S11L,'LineWidth',1.5)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend('L2 = 16.5 mm','L2 = 17 mm','L2 = 18.3 mm','L2 = 20 mm')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Step 2 - effetto di L2')

%% Studio l'effetto di W2
W2v=[26 30 34]*1e-3;
S11W=zeros(length(fst),length(W2v));
figure()                                  % qui il ciclo disegna le mesh
for m=1:length(W2v)
    massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
    [~]=translate(massa,[L2/2 0 0]);
    inferiore=shape.Rectangle('Length',L1s,'Width',Ws);
    [~]=translate(inferiore,[L1s/2 0 h1]);
    superiore=shape.Rectangle('Length',L2,'Width',W2v(m));
    [~]=translate(superiore,[L2/2 0 Htot]);
    corto1=shape.Rectangle('Length',h1,'Width',Ws);        % dalla massa alla patch inferiore
    [~]=rotateY(corto1,90);
    [~]=translate(corto1,[0 0 h1/2]);
    corto2=shape.Rectangle('Length',h2,'Width',W2v(m));        % dalla patch inferiore alla superiore
    [~]=rotateY(corto2,90);
    [~]=translate(corto2,[0 0 h1+h2/2]);
    feed=shape.Rectangle('Length',h1,'Width',wf);
    [~]=rotateY(feed,90);
    [~]=translate(feed,[ds 0 h1/2]);
    aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
    [~]=translate(aria,[L2/2 0 Htot/2]);
    blocco=shape.Box('Length',L1s,'Width',Ws,'Height',h1,'Dielectric','TMM4');   % solo sotto la driven
    [~]=translate(blocco,[L1s/2 0 h1/2]);
    metallo=massa+inferiore+superiore+corto1+corto2;
    Prova=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
    [~]=createFeed(Prova,[ds 0 0],1,'FeedShape',feed);
    mesh(Prova,'MaxEdgeLength',lato);
    Sk=sparameters(Prova,fst,Z0);
    S11W(:,m)=20*log10(abs(rfparam(Sk,1,1)));
end

figure()
plot(fst/1e9,S11W,'LineWidth',1.5)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend('W2 = 26 mm','W2 = 30 mm','W2 = 34 mm')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Step 2 - effetto di W2')

%% Salvo i risultati
save('tmm_4.mat','L1','W1','h1','d1','f1','S11min','Zin','FBW','L1s','L2','Ws','W2','h2', ...
    'ds','fst','S11s','Zs','f_ris','S11sola','L2v','S11L','W2v','S11W')
