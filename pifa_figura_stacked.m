clear all
close all
clc

% PATCH CORTOCIRCUITATA DELLA FIGURA + SECONDA PATCH STACKED (customAntenna)
% Le misure della figura sono quelle della pifa() di default di MATLAB.
% Tra le lamine c'e' aria: nella figura non si vede nessun dielettrico

%% Definisco le costanti di progetto
c=physconst('LightSpeed');
Z0=50;
fN=2.6e9;                 % frequenza centrale
fL=0.85*fN;               % inizio banda, 2.21 GHz
fH=1.15*fN;               % fine banda, 2.99 GHz
lambda0=c/fN;
dimMax=0.3*lambda0;       % limite su L, W e H, circa 34.6 mm
f=1.6e9:0.05e9:3.4e9;
lato=3e-3;                % lato massimo della mesh

%% Definisco le misure lette dalla figura
L1=30e-3;                 % patch inferiore
W1=20e-3;                 % il corto e' largo quanto la patch
h1=10e-3;
Lg=36e-3;                 % massa
Wg=36e-3;
xc=-15e-3;                % posizione del corto
d1=13e-3;                 % distanza del feed dal corto
wf=2e-3;                  % larghezza della striscia del feed
fig_f=1.7e9;              % frequenza stimata: e' quella che somiglia di piu' alla figura

%% Progetto la patch singola
massa=shape.Rectangle('Length',Lg,'Width',Wg);
inferiore=shape.Rectangle('Length',L1,'Width',W1);
[~]=translate(inferiore,[xc+L1/2 0 h1]);
corto1=shape.Rectangle('Length',h1,'Width',W1);
[~]=rotateY(corto1,90);
[~]=translate(corto1,[xc 0 h1/2]);
feed=shape.Rectangle('Length',h1,'Width',wf);
[~]=rotateY(feed,90);
[~]=translate(feed,[xc+d1 0 h1/2]);
Singola=customAntenna('Shape',massa+inferiore+corto1);
[~]=createFeed(Singola,[xc+d1 0 0],1,'FeedShape',feed);

figure()
mesh(Singola,'MaxEdgeLength',lato)
S1=sparameters(Singola,f,Z0);
S11singola=20*log10(abs(squeeze(rfparam(S1,1,1))));
[S11min,i]=min(S11singola)
f1=f(i)

%% Visualizzo le correnti come nella figura
figure()
current(Singola,fig_f,'Scale','log')      % log = logaritmo naturale
title(sprintf('Patch singola a %.2f GHz',fig_f/1e9))
figure()
current(Singola,f1,'Scale','log')
title(sprintf('Patch singola alla risonanza, %.2f GHz',f1/1e9))

%% Definisco le misure della seconda patch
L2=34e-3;                 % piu' lunga della inferiore
W2=W1;
h2=2e-3;                  % distanza tra le due patch
d2=24e-3;                 % feed spostato: a 13 mm la seconda risonanza non e' adattata
Htot=h1+h2;
dimOK=max([L1 L2 W1 W2 Htot])<dimMax      % 1 = rispetto il limite

%% Progetto lo stacked, con il feed della figura e con quello spostato
dv=[d1 d2];
S11st=zeros(length(f),length(dv));
for k=1:length(dv)
    massa=shape.Rectangle('Length',Lg,'Width',Wg);
    inferiore=shape.Rectangle('Length',L1,'Width',W1);
    [~]=translate(inferiore,[xc+L1/2 0 h1]);
    corto1=shape.Rectangle('Length',h1,'Width',W1);        % dalla massa alla patch inferiore
    [~]=rotateY(corto1,90);
    [~]=translate(corto1,[xc 0 h1/2]);
    superiore=shape.Rectangle('Length',L2,'Width',W2);
    [~]=translate(superiore,[xc+L2/2 0 Htot]);
    corto2=shape.Rectangle('Length',h2,'Width',W2);        % dalla patch inferiore alla superiore
    [~]=rotateY(corto2,90);
    [~]=translate(corto2,[xc 0 h1+h2/2]);
    feed=shape.Rectangle('Length',h1,'Width',wf);
    [~]=rotateY(feed,90);
    [~]=translate(feed,[xc+dv(k) 0 h1/2]);
    Stacked=customAntenna('Shape',massa+inferiore+corto1+superiore+corto2);
    [~]=createFeed(Stacked,[xc+dv(k) 0 0],1,'FeedShape',feed);
    figure()
    mesh(Stacked,'MaxEdgeLength',lato)
    Sst=sparameters(Stacked,f,Z0);
    S11st(:,k)=20*log10(abs(squeeze(rfparam(Sst,1,1))));
end

figure()
show(Stacked)
title('Patch stacked')

%% Trovo le risonanze dello stacked
% Sono i minimi di |S11|: punti piu' bassi dei due vicini e sotto -5 dB
s=S11st(:,2);
k=find(s(2:end-1)<s(1:end-2) & s(2:end-1)<=s(3:end) & s(2:end-1)<-5)+1;
f_ris=f(k)/1e9            % [GHz]
S11_ris=s(k)'
S11peggiore=max(s(f>=fL & f<=fH))         % il progetto chiede <= -10 dB

%% Confronto i parametri S
figure()
plot(f/1e9,S11singola,'--b','LineWidth',1.5)
hold on
plot(f/1e9,S11st(:,1),':k','LineWidth',1.5)
plot(f/1e9,S11st(:,2),'k','LineWidth',2)
yline(-10,'--r')
xline([fL fH]/1e9,'--k')
grid on
legend('Singola','Stacked, feed a 13 mm','Stacked, feed a 24 mm','Location','southwest')
xlabel('Frequenza [GHz]')
ylabel('|S_{11}| [dB]')
title('Patch singola e stacked')

%% Visualizzo correnti e guadagno alle risonanze
for n=1:length(k)
    figure()
    current(Stacked,f(k(n)),'Scale','log')
    title(sprintf('Stacked a %.2f GHz',f_ris(n)))
    G(n)=pattern(Stacked,f(k(n)),0,90,'Type','realizedgain');   % verso l'alto
end
G
