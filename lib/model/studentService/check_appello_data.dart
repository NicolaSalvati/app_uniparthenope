/// Appello d'esame mostrato allo studente.
///
/// I campi [bookable] e [motivoNonPrenotabile] arrivano dal gateway v3 e
/// servono alla UI per distinguere un appello prenotabile da uno con
/// iscrizioni chiuse o non ancora aperte, senza doverlo dedurre dalle date.
///
/// [adsceId] e [cdsId] sono gli identificativi che Esse3 pretende per
/// prenotare o annullare: arrivano insieme all'appello, cosi' la schermata
/// non deve ricavarli altrove.
///
/// Lo stesso oggetto viene salvato sul telefono da [AppelliCacheLocale]:
/// [toJson] e [fromJson] devono percio' restare simmetrici.
class CheckAppello {
  String? esame;
  int? appId;
  int? adId;
  String? stato;
  String? statoDes;
  String? docente;
  String? docenteCompleto;
  int? numIscritti;
  String? note;
  String? descrizione;
  String? dataFine;
  String? dataInizio;
  String? dataEsame;
  bool? bookable;
  String? motivoNonPrenotabile;
  int? adsceId;
  int? cdsId;

  CheckAppello(
      {this.esame,
      this.appId,
      this.adId,
      this.stato,
      this.statoDes,
      this.docente,
      this.docenteCompleto,
      this.numIscritti,
      this.note,
      this.descrizione,
      this.dataFine,
      this.dataInizio,
      this.dataEsame,
      this.bookable,
      this.motivoNonPrenotabile,
      this.adsceId,
      this.cdsId});

  CheckAppello.fromJson(Map<String, dynamic> json) {
    esame = json['esame'];
    appId = json['appId'];
    adId = json['adId'];
    stato = json['stato'];
    statoDes = json['statoDes'];
    docente = json['docente'];
    docenteCompleto = json['docente_completo'];
    numIscritti = json['numIscritti'];
    note = json['note'];
    descrizione = json['descrizione'];
    dataFine = json['dataFine'];
    dataInizio = json['dataInizio'];
    dataEsame = json['dataEsame'];
    bookable = json['bookable'];
    motivoNonPrenotabile = json['reason'] ?? json['motivoNonPrenotabile'];
    adsceId = json['adsceId'];
    cdsId = json['cdsId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['esame'] = esame;
    data['appId'] = appId;
    data['adId'] = adId;
    data['stato'] = stato;
    data['statoDes'] = statoDes;
    data['docente'] = docente;
    data['docente_completo'] = docenteCompleto;
    data['numIscritti'] = numIscritti;
    data['note'] = note;
    data['descrizione'] = descrizione;
    data['dataFine'] = dataFine;
    data['dataInizio'] = dataInizio;
    data['dataEsame'] = dataEsame;
    data['bookable'] = bookable;
    data['motivoNonPrenotabile'] = motivoNonPrenotabile;
    data['adsceId'] = adsceId;
    data['cdsId'] = cdsId;
    return data;
  }
}
