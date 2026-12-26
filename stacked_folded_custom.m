clear all
close all
clc

% STACKED FOLDED PATCH A LAMBDA/4 CON CORTO IN COMUNE (customAntenna)
%
%   z=Htot  ====================  patch superiore (parasitic), L2 x W2
%           |  sub2: schiuma   |
%   z=h1    =================     patch inferiore (driven), L1 x W1
%           | sub1: Duroid ^|
%   z=0  =====================|=========================  massa, Lg x Wg
%          x=0 (corto)     x=d_short (feed)
%
% Le tre funzioni usate dallo script stanno in fondo al file:
%   makeStackedFoldedCustom   disegna l'antenna
%   calcolaS11                fa mesh e parametri S, e controlla la passivita'
%   bandaContigua             misura la banda a -10 dB

%% ================= 1. COSTANTI E MISURE =================
%% Definisco le costanti di progetto
c=physconst('LightSpeed');
Z0=50;
fN=2.6e9;                 % frequenza centrale
fL=0.85*fN;               % inizio banda, 2.21 GHz
fH=1.15*fN;               % fine banda, 2.99 GHz
lambda0=c/fN;             % circa 115.3 mm
dimMax=0.3*lambda0        % limite su L, W e H (massa esclusa), circa 34.6 mm
fr1=2.95e9;               % risonanza voluta per la driven, vicina a fH
lambda1=c/fr1;

%% Definisco le misure iniziali
% Tutte le misure stanno nella struttura p: per provarne altre cambio solo qui
p.L1=25e-3;               % patch inferiore (driven): deve essere la piu' corta
p.L2=26e-3;               % patch superiore (parasitic)
p.W1=32e-3;
p.W2=p.W1;
p.h1=5e-3;
p.h2=7.4e-3;
p.d_short=9.5e-3;         % distanza del feed dal corto

p.Lg=65e-3;               % massa
p.Wg=40e-3;
p.xg=15e-3;               % centro della massa lungo x (il corto e' in x=0)
p.wf=2.54e-3;             % sonda da 1.27 mm: striscia larga 2 volte il diametro

%% Definisco i materiali
% customAntenna accetta solo materiali presenti nel catalogo di MATLAB, scritti
% per nome. Il Duroid 5870 e la ROHACELL 51 HF non ci sono: vanno aggiunti UNA
% volta a mano. Scrivo  openDielectricCatalog  nella Command Window, premo il
% simbolo che aggiunge una riga e inserisco:
%   nome Duroid5870       epsr 2.33   tandelta 0.0012
%   nome Rohacell51HF     epsr 1.06   tandelta 0.0002
epsr1=2.33;
epsr2=1.06;
usa_TMM4=false;           % true: sotto la driven c'e' il TMM 4 al posto del Duroid
usa_aria=false;           % true: niente blocco superiore, tra le patch c'e' aria

p.mat1='Duroid5870';
p.mat2='Rohacell51HF';

if usa_TMM4
    p.mat1='TMM4';        % questo e' gia' nel catalogo, con epsr 4.7
    epsr1=4.7;
end

% Se non li ho ancora aggiunti uso i materiali piu' vicini del catalogo
catalogo=DielectricCatalog;
nomi=cellstr(catalogo.Materials{:,1});
if ~any(strcmp(nomi,p.mat1))
    warning('%s non e'' nel catalogo: uso Teflon (epsr 2.1 invece di 2.33). Le risonanze saranno un po'' piu'' alte.',p.mat1)
    p.mat1='Teflon';
    epsr1=2.1;
end
if ~any(strcmp(nomi,p.mat2))
    warning('%s non e'' nel catalogo: uso Foam (epsr 1.03 invece di 1.06).',p.mat2)
    p.mat2='Foam';
    epsr2=1.03;
end
if usa_aria
    p.mat2='';            % vuoto: la funzione non disegna il blocco superiore
end

%% Scelgo come disegnare la scatola d'aria
% MATLAB vuole che aria, blocchi e metallo formino un volume chiuso, altrimenti
% addSubstrate si ferma con "not conformal". Provo in ordine questi modelli e
% tengo il primo che riesce a disegnare e a fare la mesh, uguale per tutto lo script
lato=lambda0/20;          % mesh per le prove
latoFine=lambda0/28;      % mesh per la verifica finale
nomeModello={'aria piu'' grande dell''antenna, con la schiuma', ...
    'aria piu'' grande dell''antenna, senza schiuma', ...
    'aria a filo della massa, senza schiuma', ...
    'aria a filo della massa, senza schiuma, metallo ideale'};
margini=[10 10 0 0]*1e-3; % quanto l'aria sporge oltre l'antenna, da ogni lato
schiuma={p.mat2,'','',''};
metalli={'Copper','Copper','Copper','PEC'};
modello=0;
for k=1:4
    p.margine=margini(k);
    p.mat2=schiuma{k};
    p.metallo=metalli{k};
    try
        Antenna=makeStackedFoldedCustom(p);
        figure(100)
        mesh(Antenna,'MaxEdgeLength',lato)
        modello=k;
        break
    catch errore
        fprintf('Modello %d (%s) non riuscito:\n%s\n\n',k,nomeModello{k},errore.message)
    end
end
if modello==0
    error('Nessun modello riuscito: copio i messaggi qui sopra.')
end
fprintf('Uso il modello %d: %s\n',modello,nomeModello{modello})
if isempty(p.mat2)
    epsr2=1;              % tra le patch c'e' aria
end

%% Controllo le dimensioni
% I blocchi hanno la stessa impronta delle patch, quindi basta un controllo solo
Htot=p.h1+p.h2
dimOK=max([p.L1 p.L2 p.W1 p.W2 Htot])<dimMax      % 1 = rispetto il limite
if p.L1>=p.L2
    error('La patch inferiore deve essere piu'' corta della superiore: L1 < L2.')
end

%% Stimo le risonanze con le formule
% Patch lambda/4, un solo bordo aperto. Non c'e' l'accoppiamento tra le patch
epseff1=(epsr1+1)/2+((epsr1-1)/2)/sqrt(1+12*p.h1/p.W1);
DeltaL1=p.h1*0.412*(epseff1+0.3)*(p.W1/p.h1+0.264)/((epseff1-0.258)*(p.W1/p.h1+0.8));
f1_an=c/(4*sqrt(epseff1)*(p.L1+DeltaL1))          % con L1=25 mm e' sotto fL!
L1_an=lambda1/(4*sqrt(epseff1))-DeltaL1           % L1 che darebbe fr1

epsrEq=Htot/(p.h1/epsr1+p.h2/epsr2);              % i due strati visti come uno solo
epseff2=(epsrEq+1)/2+((epsrEq-1)/2)/sqrt(1+12*Htot/p.W2);
DeltaL2=Htot*0.412*(epseff2+0.3)*(p.W2/Htot+0.264)/((epseff2-0.258)*(p.W2/Htot+0.8));
f2_an=c/(4*sqrt(epseff2)*(p.L2+DeltaL2))

%% ================= 2. SIMULAZIONE INIZIALE =================
%% Disegno l'antenna
Antenna=makeStackedFoldedCustom(p);

figure()
show(Antenna)
title('Stacked folded patch - misure iniziali')

%% Imposto la mesh
% Nella figura leggo il numero di tetraedri: se e' zero il dielettrico non c'e'
figure()
mesh(Antenna,'MaxEdgeLength',lato)

%% Calcolo i parametri S
f=1.9e9:0.05e9:3.3e9;
[S11dB,S,passiva]=calcolaS11(Antenna,f,Z0);
S11max=max(S11dB)         % deve essere <= 0 dB
if ~passiva
    warning('|S11| supera 0 dB: risultato non fisico. Metto usa_aria=true oppure cambio lato.')
end

figure()
plot(f/1e9,S11dB,'k','LineWidth',2)
hold on
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Misure iniziali')

%% Visualizzo l'impedenza e la carta di Smith
s11=rfparam(S,1,1);
Z=Z0*(1+s11)./(1-s11);
figure()
plot(f/1e9,real(Z),'LineWidth',1.5)
hold on
plot(f/1e9,imag(Z),'LineWidth',1.5)
yline(Z0,':k')
xline([fL fH]/1e9,'--k')
grid on
legend('R_{in}','X_{in}')
xlabel('Frequenza [GHz]')
ylabel('Z_{in} [\Omega]')
title('Impedenza di ingresso - misure iniziali')

figure()
smithplot(S)

%% ================= 3. STUDIO PARAMETRICO =================
%% Scelgo il punto di partenza dello studio
% Con le misure iniziali le due patch sono troppo lunghe: risuonano sotto la
% banda e nessun valore di L2 o d_short la recupera. Riparto da misure piu' corte,
% sempre con L1 < L2. Per studiare le misure iniziali commento questo blocco
if usa_TMM4
    p.L1=15.5e-3;         % epsr piu' alto: la driven si accorcia
    p.L2=18.5e-3;
    p.h2=6.3e-3;
    p.d_short=9e-3;
    p.xg=14e-3;
else
    p.L1=20e-3;
    p.L2=21e-3;
    p.h2=5e-3;
    p.d_short=10e-3;
    p.xg=17e-3;
end
p.W1=34e-3;
p.W2=p.W1;

fsw=[1.9e9:0.1e9:2.2e9,linspace(fL,fH,9),3.1e9:0.1e9:3.3e9];   % poche frequenze
inBanda=fsw>=fL & fsw<=fH;

%% Studio l'effetto di L2
% Piu' lunga e' la patch superiore, piu' bassa e' la sua risonanza
L2v=p.L1+[1 2 3 4 5]*1e-3;                % sempre piu' lunga della driven
S11L2=zeros(length(fsw),length(L2v));
for k=1:length(L2v)
    q=p;                                  % copia delle misure, cambio solo L2
    q.L2=L2v(k);
    Antenna=makeStackedFoldedCustom(q);
    figure(100)                           % riuso la stessa figura per le mesh
    mesh(Antenna,'MaxEdgeLength',lato)
    S11L2(:,k)=calcolaS11(Antenna,fsw,Z0);
end

figure()
plot(fsw/1e9,S11L2,'LineWidth',1.5)
hold on
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend(compose('L2 = %.1f mm',L2v*1e3),'Location','southeast')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Effetto di L2')

%% Studio l'effetto di h2
% h2 regola l'accoppiamento: sulla carta di Smith guardo il ricciolo, che si
% allarga quando le due patch si avvicinano
h2v=p.h2+[-1.5 0 1.5 3]*1e-3;
S11h2=zeros(length(fsw),length(h2v));
Sh2=cell(1,length(h2v));
for k=1:length(h2v)
    q=p;
    q.h2=h2v(k);
    Antenna=makeStackedFoldedCustom(q);
    figure(100)
    mesh(Antenna,'MaxEdgeLength',lato)
    [S11h2(:,k),Sh2{k}]=calcolaS11(Antenna,fsw,Z0);
end

figure()
plot(fsw/1e9,S11h2,'LineWidth',1.5)
hold on
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend(compose('h2 = %.1f mm',h2v*1e3),'Location','southeast')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Effetto di h2')

figure()
gammah2=zeros(length(fsw),length(h2v));
for k=1:length(h2v)
    gammah2(:,k)=rfparam(Sh2{k},1,1);
end
carta=smithplot(fsw,gammah2);
carta.LegendLabels=compose('h2 = %.1f mm',h2v*1e3);

%% Faccio la mappa al variare di L2 e d_short
% Per ogni coppia tengo il valore PEGGIORE di |S11| in banda: se e' sotto -10 dB
% tutta la banda e' adattata. E' la parte piu' lenta (25 simulazioni)
L2m=p.L1+[1 2 3 4 5]*1e-3;                % sempre piu' lunga della driven
dm=p.d_short+[-2 -1 0 1 2]*1e-3;
fmap=linspace(fL,fH,9);
peggiore=nan(length(dm),length(L2m));     % NaN = simulazione non valida
for i=1:length(dm)
    for k=1:length(L2m)
        q=p;
        q.L2=L2m(k);
        q.d_short=dm(i);
        try
            Antenna=makeStackedFoldedCustom(q);
            figure(100)
            mesh(Antenna,'MaxEdgeLength',lato)
            [S11k,~,passiva]=calcolaS11(Antenna,fmap,Z0);
            if passiva
                peggiore(i,k)=max(S11k);
            end
        catch errore                      % una mesh fallita non ferma la mappa
            warning('L2 = %.1f mm, d = %.1f mm: %s',L2m(k)*1e3,dm(i)*1e3,errore.message)
        end
    end
end
peggiore

figure()
contourf(L2m*1e3,dm*1e3,peggiore,12)
hold on
contour(L2m*1e3,dm*1e3,peggiore,[-10 -10],'r','LineWidth',3)   % dentro: |S11|<-10 dB
colorbar
xlabel('L_2 [mm]')
ylabel('d_{short} [mm]')
title('Valore peggiore di |S_{11}| in banda [dB]')

%% Scelgo la configurazione migliore
[S11best,m]=min(peggiore(:))              % min salta i NaN
if isnan(S11best)
    error('Nessuna simulazione valida nella mappa: provo usa_aria=true o un altro lato.')
end
[i,k]=ind2sub(size(peggiore),m);
p.L2=L2m(k);
p.d_short=dm(i);
plot(p.L2*1e3,p.d_short*1e3,'pw','MarkerSize',14,'MarkerFaceColor','w')
p

%% ================= 4. VERIFICA FINALE =================
%% Simulo la configurazione migliore con mesh e frequenze piu' fitte
Finale=makeStackedFoldedCustom(p);
figure()
show(Finale)
title('Configurazione finale')
figure()
mesh(Finale,'MaxEdgeLength',latoFine)

fb=linspace(fL,fH,40);                    % un punto ogni 20 MHz in banda
ff=[1.89e9:0.02e9:2.19e9,fb,3.01e9:0.02e9:3.31e9];
[S11f,Sf,passiva]=calcolaS11(Finale,ff,Z0);
if ~passiva
    warning('|S11| supera 0 dB anche nella verifica finale: risultato non affidabile.')
end
inBanda=ff>=fL & ff<=fH;
S11peggiore=max(S11f(inBanda))            % deve essere <= -10 dB

%% Calcolo la banda a -10 dB
[fmin,fmax]=bandaContigua(ff,S11f,-10)
B=(fmax-fmin)/fN                          % deve essere >= 0.30

%% Calcolo guadagno realizzato ed efficienza
G=zeros(size(fb));
for k=1:length(fb)
    G(k)=pattern(Finale,fb(k),0,90,'Type','realizedgain');     % verso l'alto
end
Glin=mean(10.^(G/10));                    % media in unita' lineari
Gmedio=10*log10(Glin)                     % deve essere >= 3 dBi
eta=efficiency(Finale,fb);
etaMedia=mean(eta)

figure()
plot(ff/1e9,S11f,'k','LineWidth',2)
hold on
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Configurazione finale')

figure()
smithplot(Sf)

figure()
yyaxis left
plot(fb/1e9,G,'LineWidth',1.5)
yline(3,'--')
ylabel('Guadagno realizzato [dBi]')
yyaxis right
plot(fb/1e9,eta*100,'LineWidth',1.5)
ylabel('Efficienza di radiazione [%]')
grid on
xlabel('Frequenza [GHz]')
title('Guadagno verso l''alto ed efficienza')

%% Calcolo la funzione obiettivo
F=(B/0.30)*(Glin/10^(3/10))

%% Verifico i vincoli (1 = rispettato, 0 = no)
Htot=p.h1+p.h2;
vincoli.banda=B>=0.30 && S11peggiore<=-10;           % larga abbastanza E centrata
vincoli.dimensioni=max([p.L1 p.L2 p.W1 p.W2 Htot])<dimMax;
vincoli.guadagno=Gmedio>=3;
vincoli
tuttiOK=vincoli.banda && vincoli.dimensioni && vincoli.guadagno

%% Trovo le risonanze in banda
% Sono i minimi di |S11|: punti piu' bassi dei due vicini. Tengo i due piu' profondi
minimi=find(S11f(2:end-1)<S11f(1:end-2) & S11f(2:end-1)<=S11f(3:end))+1;
minimi=minimi(inBanda(minimi));
[~,ordine]=sort(S11f(minimi));
minimi=minimi(ordine(1:min(2,length(ordine))));
fris=sort(ff(minimi))
if length(fris)<2
    warning('In banda vedo meno di due minimi di |S11|: le due risonanze sono fuse o fuori banda.')
end

%% Visualizzo correnti e diagrammi di radiazione alle risonanze
for k=1:length(fris)
    figure()
    current(Finale,fris(k))
    title(sprintf('Correnti a %.2f GHz',fris(k)/1e9))
    figure()
    pattern(Finale,fris(k),'Type','realizedgain')
end

%% Salvo i risultati
save('stacked_folded_custom.mat','p','f','S11dB','fsw','L2v','S11L2','h2v','S11h2', ...
    'L2m','dm','peggiore','ff','S11f','fb','G','eta','S11peggiore','fmin','fmax', ...
    'B','Gmedio','etaMedia','F','vincoli','fris','modello')

%% ================= FUNZIONI =================
function Antenna=makeStackedFoldedCustom(p)
% Disegna l'antenna con le misure contenute in p. Il corto sta in x=0.
% shape.Rectangle nasce sul piano xy, centrato nell'origine: lo sposto con
% translate, e con rotateY di 90 gradi lo metto in verticale (Length diventa z)
Htot=p.h1+p.h2;

% Lamine orizzontali
massa=shape.Rectangle('Length',p.Lg,'Width',p.Wg,'Metal',p.metallo);
[~]=translate(massa,[p.xg 0 0]);
inferiore=shape.Rectangle('Length',p.L1,'Width',p.W1,'Metal',p.metallo);
[~]=translate(inferiore,[p.L1/2 0 p.h1]);
superiore=shape.Rectangle('Length',p.L2,'Width',p.W2,'Metal',p.metallo);
[~]=translate(superiore,[p.L2/2 0 Htot]);

% Corto in comune: una parete continua da z=0 a z=Htot. La disegno in due pezzi
% che si toccano in z=h1, cosi' la patch inferiore ha un bordo a cui attaccarsi
corto1=shape.Rectangle('Length',p.h1,'Width',p.W1,'Metal',p.metallo);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[0 0 p.h1/2]);
corto2=shape.Rectangle('Length',p.h2,'Width',p.W1,'Metal',p.metallo);
[~]=rotateY(corto2,90);
[~]=translate(corto2,[0 0 p.h1+p.h2/2]);

% Sonda: striscia verticale dalla massa alla patch inferiore
sonda=shape.Rectangle('Length',p.h1,'Width',p.wf,'Metal',p.metallo);
[~]=rotateY(sonda,90);
[~]=translate(sonda,[p.d_short 0 p.h1/2]);

% Blocchi dielettrici, ognuno grande come la sua patch
sub1=shape.Box('Length',p.L1,'Width',p.W1,'Height',p.h1,'Dielectric',p.mat1);
[~]=translate(sub1,[p.L1/2 0 p.h1/2]);

dielettrici=sub1;
if ~isempty(p.mat2)
    sub2=shape.Box('Length',p.L2,'Width',p.W2,'Height',p.h2,'Dielectric',p.mat2);
    [~]=translate(sub2,[p.L2/2 0 p.h1+p.h2/2]);
    dielettrici=add(dielettrici,sub2);
end

% Scatola d'aria: non e' un materiale dell'antenna. Serve alla mesh, che vuole
% un volume chiuso con dentro tutto il metallo, anche la massa fuori dai blocchi
aria=shape.Box('Length',p.Lg+2*p.margine,'Width',p.Wg+2*p.margine, ...
    'Height',Htot+2*p.margine,'Dielectric','Air');
[~]=translate(aria,[p.xg 0 Htot/2]);
dielettrici=add(dielettrici,aria);

% Unisco i metalli, aggiungo i dielettrici e collego il feed alla massa
metalli=massa+inferiore+superiore+corto1+corto2;
Antenna=customAntenna('Shape',addSubstrate(metalli,dielettrici));
[~]=createFeed(Antenna,[p.d_short 0 0],1,'FeedShape',sonda);
end

function [S11dB,S,passiva]=calcolaS11(Antenna,f,Z0)
% La mesh va impostata prima, con mesh(Antenna,'MaxEdgeLength',lato)
S=sparameters(Antenna,f,Z0);
s11=rfparam(S,1,1);
S11dB=20*log10(abs(s11(:).'));            % in riga, come f
passiva=max(S11dB)<=0;                    % un'antenna non puo' riflettere piu' di 0 dB
end

function [fmin,fmax]=bandaContigua(f,S11dB,soglia)
% Cerca il tratto continuo piu' largo sotto soglia. I bordi li trova con una
% retta tra i due punti a cavallo della soglia
fmin=0;
fmax=0;
sotto=S11dB<=soglia;
k=1;
while k<=length(f)
    if sotto(k)
        inizio=k;
        while k<length(f) && sotto(k+1)
            k=k+1;
        end
        f1=f(inizio);
        f2=f(k);
        if inizio>1
            f1=interp1(S11dB([inizio-1 inizio]),f([inizio-1 inizio]),soglia);
        end
        if k<length(f)
            f2=interp1(S11dB([k k+1]),f([k k+1]),soglia);
        end
        if f2-f1>fmax-fmin
            fmin=f1;
            fmax=f2;
        end
    end
    k=k+1;
end
end
