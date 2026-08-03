/// Appello d'esame mostrato allo studente.
///
/// I campi [bookable] e [motivoNonPrenotabile] arrivano dal gateway v3 e
/// servono alla UI per distinguere un appello prenotabile da uno con
/// iscrizioni chiuse o non ancora aperte, senza doverlo dedurre dalle date.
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
      this.motivoNonPrenotabile});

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
    return data;
  }
}
