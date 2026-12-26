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
% Crea un oggetto antenna PIFA
Patch = pifa();

% Imposta le dimensioni del radiatore
Patch.Length = L_an;     % Lunghezza della patch
Patch.Width  = W1;       % Larghezza della patch
Patch.Height = h1;       % Altezza della patch sopra il piano di massa

% Imposta le dimensioni del piano di massa (55 mm × 55 mm)
Patch.GroundPlaneLength = 55e-3;
Patch.GroundPlaneWidth  = 55e-3;

% Imposta la larghezza del pin di cortocircuito uguale a quella della patch,
% così da estenderlo su tutto il lato
Patch.ShortPinWidth = W1;

% Posiziona il punto di alimentazione rispetto al centro della patch
Patch.FeedOffset = [-L_an/2 + d1, 0];

% Assegna il substrato dielettrico e il conduttore in rame
Patch.Substrate = TMM4;
Patch.Conductor = metal('Copper');

% Apre una figura e visualizza la geometria dell'antenna
figure()
show(Patch)

%% Imposto la mesh
figure()
mesh(Patch,'MaxEdgeLength',lambda0/28)

%% Calcolo i parametri S con la L1 delle formule
S_an=sparameters(Patch,f,Z0);

%% Accorcio la patch per portare la risonanza a 2.95 GHz
% Se la risonanza e' troppo bassa diminuisco L1, se e' troppo alta la aumento
% Imposta la lunghezza della patch a 9,81 mm
L1 = 9.81e-3;
Patch.Length = L1;

% Aggiorna la posizione del punto di alimentazione
Patch.FeedOffset = [-L1/2 + d1, 0];

% Crea una nuova figura e genera la mesh dell'antenna.
% MaxEdgeLength imposta la dimensione massima degli elementi della mesh
% in funzione della lunghezza d'onda lambda0.
figure()
mesh(Patch, 'MaxEdgeLength', lambda0/28)

% Calcola i parametri S dell'antenna alle frequenze f,
% utilizzando l'impedenza di riferimento Z0
S1 = sparameters(Patch, f, Z0);
%% Confronto i parametri S
% Crea una figura e visualizza il parametro S di S_an
figure()
rfplot(S_an)
hold on

% Sovrappone il parametro S di S1 per confrontare i due risultati
rfplot(S1)

% Aggiunge la linea orizzontale a -10 dB, usata come riferimento
yline(-10, '--r')

% Aggiunge le linee verticali alle frequenze fL e fH,
% convertite da Hz a GHz
xline([fL fH]/1e9, '--k')

% Aggiunge la legenda e il titolo al grafico
legend('L1 delle formule', 'L1 = 9.81 mm')
title('Step 1 - patch driven')

% Crea una figura separata con il diagramma di Smith di S1
figure()
smithplot(S1)

%% Leggo risonanza e banda
% Estrae il parametro S11 dalla matrice dei parametri S
s11 = rfparam(S1, 1, 1);

% Converte il modulo di S11 in decibel
S11dB = 20*log10(abs(s11));

% Trova il valore minimo di S11 in dB e il relativo indice
[S11min, i] = min(S11dB);

% Ricava la frequenza corrispondente al minimo
f1 = f(i);

% Calcola l'impedenza d'ingresso alla frequenza del minimo,
% a partire dal coefficiente di riflessione S11 e dall'impedenza Z0
Zin = Z0*(1 + s11(i))/(1 - s11(i));

% Seleziona le frequenze per cui S11 è inferiore o uguale a -10 dB
banda = f(S11dB <= -10);

% Calcola la larghezza di banda frazionaria rispetto alla frequenza f1
FBW = (max(banda) - min(banda))/f1;

%% Visualizzo l'impedenza
% Crea una nuova figura
figure()

% Calcola l'impedenza d'ingresso in funzione della frequenza
Z = Z0*(1 + s11)./(1 - s11);

% Traccia la parte reale dell'impedenza, cioè la resistenza d'ingresso
plot(f/1e9, real(Z))
hold on

% Sovrappone la parte immaginaria, cioè la reattanza d'ingresso
plot(f/1e9, imag(Z))

% Attiva la griglia per facilitare la lettura del grafico
grid on

% Aggiunge la legenda per distinguere resistenza e reattanza
legend('R_{in}', 'X_{in}')

% Etichetta gli assi: frequenza in GHz e impedenza in ohm
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')


%% Visualizzo il diagramma di radiazione
figure()
pattern(Patch,f1,'Type','realizedgain')

%% Visualizzo le correnti
figure()
current(Patch,f1)

%% ================= PARTE B - STEP 2: PATCH STACKED =================
%% Definisco i materiali dello stacked
% Sotto: TMM 4 (nel catalogo MATLAB ha epsr = 4.7)
% Sopra: ROHACELL 71 HF, epsr = 1.07. Nel modello metto aria, perche' con la
% schiuma MATLAB dava |S11| > 0 dB
epsr2=1.07;
h2=7.4e-3;                % da confermare a catalogo
Htot=h1+h2;

%% Stimo la lunghezza della patch superiore con le formule
fr2=2.30e9;               % vicino al bordo basso della banda
W2=34e-3;                 % uguale per le due patch, hanno il corto in comune
epsrEq=Htot/(h1/epsr1+h2/epsr2);          % i due strati visti come uno solo
epseff2=(epsrEq+1)/2+((epsrEq-1)/2)/sqrt(1+12*Htot/W2);
DeltaL2=Htot*0.412*(epseff2+0.3)*(W2/Htot+0.264)/((epseff2-0.258)*(W2/Htot+0.8));
L2_an=c/(4*fr2*sqrt(epseff2))-DeltaL2     % non tiene conto dell'accoppiamento

%% Scelgo le misure finali
L1s=15.1e-3;              % patch inferiore (driven)
L2s=18.3e-3;              % patch superiore
ds=9e-3;                  % feed dal corto: come in figura tocca solo la patch inferiore
wf=2e-3;                  % larghezza della striscia del feed
Lgs=50.3e-3;              % massa
Wgs=36e-3;
lato=2.3e-3;              % lato massimo della mesh

%% Progetto lo stacked
% Il corto e' in x=0. Le pareti verticali sono rettangoli ruotati di 90 gradi
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2s/2 0 0]);
inferiore=shape.Rectangle('Length',L1s,'Width',W2);
[~]=translate(inferiore,[L1s/2 0 h1]);
superiore=shape.Rectangle('Length',L2s,'Width',W2);
[~]=translate(superiore,[L2s/2 0 Htot]);
corto1=shape.Rectangle('Length',h1,'Width',W2);        % dalla massa alla patch inferiore
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
corto2=shape.Rectangle('Length',h2,'Width',W2);        % dalla patch inferiore alla superiore
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 h1+h2/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2s/2 0 Htot/2]);
blocco=shape.Box('Length',L1s,'Width',W2,'Height',h1,'Dielectric','TMM4');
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

% Con alcune mesh MATLAB ignora il TMM 4 senza avvisare. A 100 MHz mi aspetto
% circa 4e-6 ohm. Se viene sotto 1e-6 cambio lato (2.4, 2.5, 2.7 mm) e rilancio
R_stacked=real(impedance(Stacked,0.1e9))

%% Calcolo i parametri S dello stacked
fst=sort([2.0e9:0.05e9:3.2e9,fL,fH]);
Sst=sparameters(Stacked,fst,Z0);
s11s=rfparam(Sst,1,1);
S11s=20*log10(abs(s11s));

%% Progetto la sola patch inferiore
% Stessa antenna di prima, senza patch superiore e senza corto2
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2s/2 0 0]);
inferiore=shape.Rectangle('Length',L1s,'Width',W2);
[~]=translate(inferiore,[L1s/2 0 h1]);
corto1=shape.Rectangle('Length',h1,'Width',W2);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2s/2 0 Htot/2]);
blocco=shape.Box('Length',L1s,'Width',W2,'Height',h1,'Dielectric','TMM4');
[~]=translate(blocco,[L1s/2 0 h1/2]);

metallo=massa+inferiore+corto1;
Sola1=customAntenna('Shape',addSubstrate(metallo,add(aria,blocco)));
[~]=createFeed(Sola1,[ds 0 0],1,'FeedShape',feed);

figure()
show(Sola1)
title('Sola patch inferiore')

figure()
mesh(Sola1,'MaxEdgeLength',lato)
R_sola1=real(impedance(Sola1,0.1e9))      % anche qui circa 4e-6 ohm

%% Progetto la sola patch superiore
% Tolgo la patch inferiore e prolungo il feed fino alla patch superiore
massa=shape.Rectangle('Length',Lgs,'Width',Wgs);
[~]=translate(massa,[L2s/2 0 0]);
superiore=shape.Rectangle('Length',L2s,'Width',W2);
[~]=translate(superiore,[L2s/2 0 Htot]);
corto1=shape.Rectangle('Length',h1,'Width',W2);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 h1/2]);
corto2=shape.Rectangle('Length',h2,'Width',W2);
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 h1+h2/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[ds 0 h1/2]);
prolunga=shape.Rectangle('Length',h2,'Width',wf);
[~]=rotateY(prolunga,90);
[~]=translate(prolunga,[ds 0 h1+h2/2]);
aria=shape.Box('Length',Lgs,'Width',Wgs,'Height',Htot,'Dielectric','Air');
[~]=translate(aria,[L2s/2 0 Htot/2]);
blocco=shape.Box('Length',L1s,'Width',W2,'Height',h1,'Dielectric','TMM4');
[~]=translate(blocco,[L1s/2 0 h1/2]);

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
title('Step 2 - stacked e risonanze singole')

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
title('Step 2 - guadagno realizzato')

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
save('Step1_Step2_StackedPatch.mat','L1','W1','h1','d1','f1','S11min','Zin','FBW', ...
    'L1s','L2s','W2','h2','ds','Lgs','Wgs','fst','S11s','Gs','S11max','Gmedio','FBWs', ...
    'fsola','S11sola1','S11sola2')
