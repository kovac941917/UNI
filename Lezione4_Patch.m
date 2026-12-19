% Lezione4_Patch.m
% Trascrizione in codice di "Patch.pdf" (stampa di Lezione4-Patch.m, A. Mostaccio).
% Progetto di un'antenna patch microstrip rettangolare a 2.45 GHz con le formule
% analitiche (modello a linea di trasmissione), analisi full-wave con l'Antenna
% Toolbox e variante con slot (customAntennaGeometry + reflector).
% Richiede: Antenna Toolbox e RF Toolbox (per rfplot).
% I riferimenti "PDF p.X" indicano la pagina del PDF da cui viene il blocco.

%% Parametri di progetto (PDF p.1)
f0 = 2.45e9;                          % frequenza di risonanza [Hz]
f = 1.8e9:0.05e9:3e9;                 % banda di analisi [Hz]
lambda0 = physconst('LightSpeed')/f0; % lunghezza d'onda nel vuoto [m]
Rin = 50;                             % impedenza d'ingresso desiderata [ohm]

%% Proprieta' del materiale (PDF p.1)
epsr = 2.94;          % permittivita' relativa del substrato
tandelta = 9e-4;      % tangente di perdita
t1Layer = 5.08e-4;    % spessore di un singolo strato [m]

%% Formule analitiche della patch (PDF p.1)
% Spessore massimo del substrato per cui valgono le formule analitiche
hMAX = 0.3*lambda0/(2*pi*sqrt(epsr));
h = 2*t1Layer;        % spessore usato: due strati

if h > hMAX
    disp('Substrate thickness too high!')
end

% Larghezza della patch: W = lambda0/2 * sqrt(2/(epsr+1))
W = (lambda0/2)*sqrt(2/(epsr+1));

% Permittivita' efficace
epseff = (epsr+1)/2 + ((epsr-1)/2)/(sqrt(1+12*h/W));

% Allungamento dovuto ai campi di frangia (Hammerstad)
DeltaL = h*0.412*(epseff+0.3)*(W/h+0.264)/((epseff-0.258)*(W/h+0.8));

% Lunghezza efficace e lunghezza fisica
Leff = physconst('LightSpeed')/(2*f0*sqrt(epseff));
L = Leff - 2*DeltaL;

% Costante di propagazione e numero d'onda nel vuoto
% (nel PDF beta usa sqrt(epsr); con sqrt(epseff) sarebbe piu' accurato)
beta = 2*pi*(sqrt(epsr)/lambda0);
k0 = 2*pi/lambda0;

% Resistenza di radiazione al bordo: Rr = 60*lambda0/W / (1 - (k0*h)^2/24)
Rr = 60*lambda0/W*(1-1/24*(k0*h)^2)^(-1);

% Posizione dell'alimentazione per avere Rin: Rin = Rr*cos^2(beta*Lfeed)
Lfeed = 1/beta*acos(sqrt(Rin/Rr));

%% Progetto della patch (PDF p.1)
Patch = patchMicrostrip();

Patch.FeedOffset = [Lfeed,0];   % offset dal centro della patch lungo x
Patch.Length = L;
Patch.Width = W;
Patch.GroundPlaneLength = 2*L;
Patch.GroundPlaneWidth = 2*W;

show(Patch)

%% Assegno i materiali alla patch (PDF p.1)
Patch.Conductor = metal("Name",'Copper');
Duroid5880 = dielectric('Name','Duroid5880','EpsilonR',epsr,'LossTangent',tandelta);
Patch.Height = 2*h;   % come nel PDF (nota: e' il doppio dell'h usato nelle formule)
Patch.Substrate = Duroid5880;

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
GND = reflector(GroundPlaneLength=2*L, GroundPlaneWidth=2*W, Substrate=Duroid5880, ...
    Spacing=2*h, Exciter=SlottedPatch, Conductor=metal("Name",'Copper'));

figure()
show(GND)

figure()
mesh(GND,"MaxEdgeLength",lambda0/10)

%% Parametri S della patch con slot (PDF p.2)
S_slot = sparameters(GND,f);
figure()
rfplot(S_slot)
