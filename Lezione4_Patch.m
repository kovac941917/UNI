% Lezione4_Patch.m
% Trascrizione in codice di "Patch.pdf" (stampa di Lezione4-Patch.m, A. Mostaccio),
% aggiornata con i DATI DI PROGETTO: patch stacked (driven + parassita) a 2.6 GHz,
% banda 2.21-2.99 GHz, substrato inferiore RO4725JXR e spaziatore in Foam.
% Struttura:
%   1) specifiche e formule analitiche sulla patch inferiore (driven);
%   2) analisi full-wave della sola patch driven (patchMicrostrip);
%   3) patch stacked: driven su RO4725JXR + parassita sopra il Foam (pcbStack);
%   4) variante con slot (customAntennaGeometry + reflector), come nel PDF.
% Richiede: Antenna Toolbox e RF Toolbox (per rfplot).
% I riferimenti "PDF p.X" indicano la pagina del PDF da cui viene il blocco.

%% Specifiche di progetto (tabella di progetto, fN = 2600 MHz)
c = physconst('LightSpeed');
f0   = 2.6e9;                   % frequenza centrale fN [Hz]
fmin = 2.21e9;                  % estremo inferiore della banda richiesta [Hz]
fmax = 2.99e9;                  % estremo superiore della banda richiesta [Hz]
B    = (fmax-fmin)/f0;          % banda percentuale richiesta (~30%)
f = 2.0e9:0.05e9:3.2e9;         % banda di analisi [Hz] (contiene 2.21-2.99 GHz)
lambda0 = c/f0;                 % lunghezza d'onda nel vuoto (~115.4 mm)
Rin = 50;                       % impedenza d'ingresso desiderata [ohm]

% Criterio di banda (VSWR <= S): B = (S-1)/(QT*sqrt(S))  =>  QT <= (S-1)/(B*sqrt(S))
S_vswr = 2;
QTmax = (S_vswr-1)/(B*sqrt(S_vswr));   % ~2.36: il singolo patch (banda 1-3%) non basta
fprintf('Banda richiesta B = %.1f %%  ->  QT <= %.2f\n', 100*B, QTmax);

%% Proprieta' dei materiali
% Substrato inferiore (driven): RO4725JXR
epsr1 = 2.55;          % permittivita' relativa
tandelta1 = 0.0022;    % tangente di perdita
h1 = 1.524e-3;         % spessore [m]

% Strato intermedio (spaziatore): Foam
epsr2 = 1.07;          % permittivita' relativa
tandelta2 = 0;         % tangente di perdita (non indicata negli appunti: Foam ~ senza perdite)
h2 = 7e-3;             % spessore [m]: partire con 0.05-0.08*lambda0 (circa 6-9 mm)

% Alias usati dalle sezioni del PDF (patch singola sul solo strato inferiore)
epsr = epsr1;
tandelta = tandelta1;
h = h1;

%% Formule analitiche della patch inferiore (driven) (PDF p.1)
% Spessore massimo per non eccitare il modo TM0 (onde superficiali), calcolato a fmax
hMAX = 0.3*c/(2*pi*fmax*sqrt(epsr1));   % ~3.00 mm

if h1 > hMAX
    disp('Substrate thickness too high!')
end

% Larghezza della patch: W = c/(2 f0) * sqrt(2/(epsr+1))
W = c/(2*f0)*sqrt(2/(epsr+1));          % ~43.3 mm

% Permittivita' efficace
epseff = (epsr+1)/2 + ((epsr-1)/2)/(sqrt(1+12*h/W));   % ~2.42

% Allungamento dovuto ai campi di frangia (Hammerstad)
DeltaL = h*0.412*(epseff+0.3)*(W/h+0.264)/((epseff-0.258)*(W/h+0.8));

% Lunghezza efficace e lunghezza fisica
Leff = c/(2*f0*sqrt(epseff));
L = Leff - 2*DeltaL;                    % ~35.5 mm

% Numero d'onda nel vuoto
k0 = 2*pi/lambda0;

% Conduttanza di radiazione e resistenza al bordo:
% Gs = W/(120*lambda0) * (1 - (k0*h)^2/24),   Rr = 1/(2*Gs)   (~160 ohm)
Gs = W/(120*lambda0)*(1-(k0*h)^2/24);
Rr = 1/(2*Gs);

% Posizione dell'alimentazione per avere Rin, misurata DAL BORDO della patch:
% l1 = L/pi * acos(sqrt(Rin/Rr))   (~11.1 mm)
beta = pi/L;
l1 = 1/beta*acos(sqrt(Rin/Rr));
% patchMicrostrip e pcbStack vogliono l'offset rispetto al CENTRO della patch
Lfeed = L/2 - l1;

fprintf('W1 = %.2f mm, L1 = %.2f mm, eps_eff = %.3f, DeltaL = %.3f mm\n', W*1e3, L*1e3, epseff, DeltaL*1e3);
fprintf('Rr = %.1f ohm, feed a %.2f mm dal bordo (%.2f mm dal centro)\n', Rr, l1*1e3, Lfeed*1e3);

% Nomi del progetto stacked per la patch inferiore
W1 = W;
L1 = L;

%% Progetto della patch driven (PDF p.1)
Patch = patchMicrostrip();

Patch.FeedOffset = [Lfeed,0];   % offset dal centro della patch lungo x
Patch.Length = L;
Patch.Width = W;
Patch.GroundPlaneLength = 2*L;
Patch.GroundPlaneWidth = 2*W;

show(Patch)

%% Assegno i materiali alla patch (PDF p.1)
Patch.Conductor = metal("Name",'Copper');
RO4725JXR = dielectric('Name','RO4725JXR','EpsilonR',epsr1,'LossTangent',tandelta1);
Patch.Height = h1;    % spessore del solo RO4725JXR (nel PDF era 2*h)
Patch.Substrate = RO4725JXR;

show(Patch);
%% Controllo la mesh (PDF p.1-2)
mesh(Patch,"MaxEdgeLength",lambda0/10)

%% Calcolo i parametri elettrici (PDF p.2)
S = sparameters(Patch,f);
figure()
rfplot(S)

%% Visualizzo il diagramma di radiazione (PDF p.2)
p = PatternPlotOptions('Transparency',0.5);
figure()
pattern(Patch,f0,PatternOptions=p)

%% Visualizzo le correnti (PDF p.2)
figure()
current(Patch,f0);

%% Visualizzo il campo E (PDF p.2)
figure()
EHfields(Patch,f0)

%% Patch stacked: driven su RO4725JXR + parassita sopra il Foam
% La patch inferiore (eps_r1 = 2.55) e quella superiore (nel Foam, eps_r2 = 1.07)
% risuonano a due frequenze vicine f_r1 e f_r2: sfasandole leggermente si ottiene
% il doppio minimo di |S11| centrato intorno a 2.6 GHz.
% Punto di partenza pratico: W2 ~ W1 e L2 ~ 1.05-1.15 * L1 (circa 37-41 mm).
W2 = W1;
L2 = 1.10*L1;

% Piano di massa: come per la patch singola, 2x le dimensioni della patch piu' grande
Lg = 2*max(L1,L2);
Wg = 2*max(W1,W2);

Foam = dielectric('Name','Foam','EpsilonR',epsr2,'LossTangent',tandelta2,'Thickness',h2);
RO4725JXRstack = dielectric('Name','RO4725JXR','EpsilonR',epsr1,'LossTangent',tandelta1,'Thickness',h1);

ParasiticPatch = antenna.Rectangle('Length',L2,'Width',W2);
DrivenPatch    = antenna.Rectangle('Length',L1,'Width',W1);
GroundPlane    = antenna.Rectangle('Length',Lg,'Width',Wg);

Stacked = pcbStack;
Stacked.Name = 'Stacked patch 2.6 GHz';
Stacked.BoardShape = GroundPlane;
Stacked.BoardThickness = h1 + h2;
% Strati dall'alto verso il basso: parassita / Foam / driven / RO4725JXR / massa
Stacked.Layers = {ParasiticPatch, Foam, DrivenPatch, RO4725JXRstack, GroundPlane};
% Sonda coassiale: dalla patch driven (strato 3) al piano di massa (strato 5)
Stacked.FeedLocations = [Lfeed, 0, 3, 5];
Stacked.FeedDiameter = 1.2e-3;
Stacked.Conductor = metal("Name",'Copper');

figure()
show(Stacked)

figure()
mesh(Stacked,"MaxEdgeLength",lambda0/10)

%% Parametri S della patch stacked
S_stack = sparameters(Stacked,f);
figure()
rfplot(S_stack)
hold on
xline([fmin fmax]/1e9,'--k')               % estremi della banda richiesta
yline(20*log10((S_vswr-1)/(S_vswr+1)),':r') % |S11| per VSWR = 2 (~ -9.5 dB)
hold off
title('Patch stacked: |S_{11}| con banda richiesta 2.21-2.99 GHz')

% Se il doppio minimo non copre la banda: agire su h2 (piu' spesso = risonanze
% piu' separate e banda piu' larga), su L2/L1 e sulla posizione del feed Lfeed.

%% Diagramma di radiazione della patch stacked
figure()
pattern(Stacked,f0,PatternOptions=p)

%% Progetto una patch con slot (PDF p.2)
b1 = antenna.Rectangle("Length",L,Width=W);       % contorno della patch
boundary1 = getShapeVertices(b1);
b2 = antenna.Rectangle('Length',L/10,'Width',W/3); % slot rettangolare

b2 = translate(b2,[-Lfeed/2,0,0]);                 % sposto lo slot
boundary2 = getShapeVertices(b2);

% Patch meno slot: operazione booleana 'P1-P2'
SlottedPatch = customAntennaGeometry("Boundary",{boundary1,boundary2},'Operation','P1-P2');
SlottedPatch.FeedLocation = [Lfeed,0,0];

figure()
show(SlottedPatch)

%% Aggiungo il piano di massa (PDF p.2)
GND = reflector(GroundPlaneLength=2*L, GroundPlaneWidth=2*W, Substrate=RO4725JXR, ...
    Spacing=h1, Exciter=SlottedPatch, Conductor=metal("Name",'Copper'));

figure()
show(GND)

figure()
mesh(GND,"MaxEdgeLength",lambda0/10)

%% Parametri S della patch con slot (PDF p.2)
S_slot = sparameters(GND,f);
figure()
rfplot(S_slot)
