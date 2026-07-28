import 'dart:convert';
import 'package:appuniparthenope/core/logger.dart';
import 'package:appuniparthenope/model/studentService/calendar_data.dart';
import 'package:appuniparthenope/model/studentService/student_course_data.dart';
import 'package:appuniparthenope/model/studentService/exam_data.dart';
import 'package:appuniparthenope/provider/auth_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:appuniparthenope/model/user_data_login.dart';
import 'package:provider/provider.dart';

import '../model/studentService/reservation_data.dart';
import '../provider/exam_provider.dart';

class ApiStudentService {
  final String baseUrl = "https://api.uniparthenope.it";

  // ---------------------------------------------------------------------
  // Dipartimento dello studente.
  //
  // Portato dal branch di redesign di un contributore (repo locale
  // app_uniparthenope, non su git): l'endpoint precedente
  // /students/departmentInfo/{stuId} risulta dismesso dal server (HTTP
  // 410, gennaio 2026). Qui si deduce il dipartimento dal nome del corso
  // di studio, gia' disponibile in locale, e si usa la rete solo come
  // ultimo ripiego. Se qualcosa non torna con i dati del dipartimento in
  // futuro, il primo posto da controllare e' questo blocco.
  // ---------------------------------------------------------------------

  /// Tabella corso di studio -> dipartimento dell'Ateneo.
  ///
  /// Le regole si valutano in ordine e vince la prima parola chiave
  /// trovata nel nome del corso; per ritoccare le associazioni basta
  /// aggiornare le parole chiave qui sotto.
  static const List<MapEntry<List<String>, String>> _regoleDipartimento = [
    MapEntry(
      ['ingegneria'],
      'Dipartimento di Ingegneria',
    ),
    MapEntry(
      ['giurisprudenza', 'forense', 'legislazione'],
      'Dipartimento di Giurisprudenza',
    ),
    MapEntry(
      ['motorie', 'sportive', 'benessere', 'nutrizione'],
      'Dipartimento di Scienze Mediche, Motorie e del Benessere',
    ),
    MapEntry(
      [
        'informatica',
        'biolog',
        'nautic',
        'aeronautic',
        'ambient',
        'fisica',
        'tecnologie',
        'meteorolog',
      ],
      'Dipartimento di Scienze e Tecnologie',
    ),
    MapEntry(
      ['quantitativ', 'statistica', 'marketing'],
      'Dipartimento di Studi Aziendali e Quantitativi',
    ),
    MapEntry(
      ['aziendal', 'management', 'turismo', 'moda'],
      'Dipartimento di Studi Aziendali ed Economici',
    ),
    MapEntry(
      ['giuridic', 'commercio', 'finanz', 'econom'],
      'Dipartimento di Studi Economici e Giuridici',
    ),
  ];

  /// Deduce il dipartimento dal nome del corso di studio (gia'
  /// disponibile in locale, senza bisogno di rete). Restituisce null se
  /// nessuna parola chiave corrisponde: in quel caso il chiamante deve
  /// mostrare il nome originale del corso/struttura, senza forzature.
  static String? dipartimentoDaCorso(String? corso) {
    if (corso == null || corso.trim().isEmpty) {
      return null;
    }
    final corsoMinuscolo = corso.toLowerCase();
    for (final regola in _regoleDipartimento) {
      for (final parolaChiave in regola.key) {
        if (corsoMinuscolo.contains(parolaChiave)) {
          return regola.value;
        }
      }
    }
    AppLogger.warning('nessun dipartimento associato al corso "$corso"');
    return null;
  }

  /// Recupera dal server la struttura didattica dello studente, da usare
  /// solo come ultimo ripiego se il corso di studio non basta a dedurre
  /// il dipartimento.
  ///
  /// Endpoint: GET carriere-service-v1/carriere/{stuId}.
  /// (Sostituisce /students/departmentInfo/{stuId}, dismesso dal server
  /// con HTTP 410 a gennaio 2026.) In caso di problemi restituisce null
  /// e la tessera mostra un trattino, senza bloccarsi.
  Future<String?> studentDepartmentInfo(
      User student, BuildContext context) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final selectedCareer = authProvider.selectedCareer;
      if (selectedCareer == null) {
        return null;
      }

      final String stuId = selectedCareer['stuId'].toString();
      final String password = authProvider.password!;
      final String userId = student.userId.toString();

      final intestazioni = {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
      };

      final candidati = [
        '$baseUrl/carriere-service-v1/carriere/$stuId',
        'https://uniparthenope.esse3.cineca.it'
            '/e3rest/api/carriere-service-v1/carriere/$stuId',
      ];

      for (final indirizzo in candidati) {
        final response =
            await http.get(Uri.parse(indirizzo), headers: intestazioni);

        AppLogger.info(
            'carriere (stuId $stuId) $indirizzo -> ${response.statusCode}: ${response.body}');

        if (response.statusCode == 200) {
          return _cercaChiaviStruttura(json.decode(response.body));
        }
      }

      return null;
    } catch (e) {
      AppLogger.error('departmentInfo non disponibile', e);
      return null;
    }
  }

  /// Cerca in profondita' le sole chiavi delle strutture didattiche.
  static String? _cercaChiaviStruttura(dynamic dati) {
    if (dati is Map) {
      const chiaviStruttura = ['dipDes', 'depDes', 'strutturaDes', 'facDes'];
      for (final chiave in chiaviStruttura) {
        final valore = dati[chiave];
        if (valore is String && valore.trim().isNotEmpty) {
          return valore.trim();
        }
      }
      for (final valore in dati.values) {
        final trovato = _cercaChiaviStruttura(valore);
        if (trovato != null) {
          return trovato;
        }
      }
    } else if (dati is List) {
      for (final elemento in dati) {
        final trovato = _cercaChiaviStruttura(elemento);
        if (trovato != null) {
          return trovato;
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> studentTotalExamsStats(
      User student, BuildContext context) async {
    try {
      // Salva i riferimenti SUBITO
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final selectedCareer = authProvider.selectedCareer;

      if (selectedCareer == null) {
        throw Exception('Nessuna carriera selezionata trovata');
      }

      // Salva in variabili locali
      final String matId = selectedCareer['matId'].toString();
      final String password = authProvider.password!;
      final String userId = student.userId.toString();

      final url =
          Uri.parse('$baseUrl/UniparthenopeApp/v1/students/totalExams/$matId');

      final response = await http.get(url, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
      });

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return data;
      } else if (response.statusCode == 500) {
        throw Exception(
            'Errore del server durante il caricamento delle statistiche dello studente');
      } else {
        throw Exception('Errore durante caricamento statistiche studente');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> studentAverage(
      BuildContext context, User student, String averageType) async {
    try {
      // Salva i riferimenti SUBITO
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final selectedCareer = authProvider.selectedCareer;

      if (selectedCareer == null) {
        throw Exception('Nessuna carriera selezionata trovata');
      }

      // Salva in variabili locali
      final String matId = selectedCareer['matId'].toString();
      final String password = authProvider.password!;
      final String userId = student.userId.toString();

      final url = Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/average/$matId/$averageType');

      AppLogger.info(
        'AVERAGE API start type=$averageType matId=$matId userId=$userId url=$url',
      );

      final response = await http.get(url, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
      });

      AppLogger.info(
        'AVERAGE API response type=$averageType status=${response.statusCode} body=${response.body.length > 300 ? response.body.substring(0, 300) : response.body}',
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        return data;
      } else if (response.statusCode == 500) {
        throw Exception(
            'Errore del server durante il caricamento della media $averageType dello studente');
      } else {
        throw Exception('Errore durante caricamento della media studente');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<ExamData>> getStudentExams(
      User student, BuildContext context) async {
    try {
      // Salva i riferimenti SUBITO
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final selectedCareer = authProvider.selectedCareer;

      if (selectedCareer == null) {
        throw Exception('Nessuna carriera selezionata trovata');
      }

      // Salva in variabili locali
      final String matId = selectedCareer['matId'].toString();
      final String password = authProvider.password!;
      final String userId = student.userId.toString();

      final url =
          Uri.parse('$baseUrl/UniparthenopeApp/v2/students/myExams/$matId');

      final response = await http.get(url, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
      });

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as List<dynamic>;
        return jsonData.map((data) => ExamData.fromJson(data)).toList();
      } else if (response.statusCode == 500) {
        throw Exception(
            'Errore del SERVER durante il caricamento degli esami dello studente');
      } else {
        throw Exception('Errore durante caricamento esami dello studente');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getPianoId(
      User student, BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final studentProvider =
        Provider.of<ExamDataProvider>(context, listen: false);
    final selectedCareer = authProvider.selectedCareer;

    if (selectedCareer == null) {
      throw Exception('Nessuna carriera selezionata trovata');
    }

    String stuId = selectedCareer['stuId'].toString();
    final String password = authProvider.password!;

    final url =
        Uri.parse('$baseUrl/UniparthenopeApp/v1/students/pianoId/$stuId');

    final response = await http.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("${student.userId}:$password"))}',
    });

    if (response.statusCode == 200) {
      final pianoIdMap = jsonDecode(response.body);
      final pianoId = pianoIdMap['pianoId']
          ?.toString(); // Assicurati di estrarre pianoId correttamente

      if (pianoId == null) {
        throw Exception('Il pianoId non è disponibile');
      }

      studentProvider.setPianoId(pianoId); // Passa il pianoId come stringa
      return pianoIdMap;
    } else if (response.statusCode == 404) {
      throw Exception('Attualmente non è possibile determinare i tuoi corsi');
    } else if (response.statusCode == 500) {
      throw Exception('Errore del SERVER durante il caricamento di pianoId');
    } else {
      throw Exception('Errore durante caricamento del pianoId');
    }
  }

  Future<List<CourseInfo>> getAllCourse(
      User student, BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final selectedCareer = authProvider.selectedCareer;

    if (selectedCareer == null) {
      throw Exception('Nessuna carriera selezionata trovata');
    }

    String stuId = selectedCareer['stuId'].toString();
    final String password = authProvider.password!;

    final pianoIdMap = await getPianoId(student, context);
    final pianoId =
        pianoIdMap['pianoId']?.toString(); // Controlla se il pianoId è null

    if (pianoId == null) {
      throw Exception('Il pianoId non è disponibilie');
    }

    final url = Uri.parse(
        '$baseUrl/UniparthenopeApp/v1/students/exams/$stuId/$pianoId');

    final response = await http.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("${student.userId}:$password"))}',
    });

    if (response.statusCode == 200) {
      final jsonData = jsonDecode(response.body) as List<dynamic>;
      final rawCourses = jsonData
          .whereType<Map<String, dynamic>>()
          .map((data) => CourseInfo.fromJson(data))
          .toList();

      final filteredCourses = <CourseInfo>[];
      int invalidCount = 0;

      for (final course in rawCourses) {
        final nome = course.nome.trim();
        final codice = course.codice.trim();
        final hasValidYear = course.annoId > 0;
        final isValid = course.adId > 0 &&
            course.adsceId > 0 &&
            nome.isNotEmpty &&
            course.cfu > 0 &&
            codice.isNotEmpty &&
            hasValidYear;

        if (!isValid) {
          invalidCount++;
          AppLogger.warning(
            'COURSE FILTER dropped adId=${course.adId} adsceId=${course.adsceId} codice="${course.codice}" nomeLen=${nome.length} cfu=${course.cfu} annoId=${course.annoId}',
          );
          continue;
        }
        filteredCourses.add(course);
      }

      final dedupByKey = <String, CourseInfo>{};
      int duplicatesRemoved = 0;

      for (final course in filteredCourses) {
        final key = course.adId > 0
            ? 'ad:${course.adId}'
            : 'cod:${course.codice.trim()}';
        final existing = dedupByKey[key];
        if (existing == null) {
          dedupByKey[key] = course;
          continue;
        }

        final existingScore = _courseCompletenessScore(existing);
        final incomingScore = _courseCompletenessScore(course);

        if (incomingScore > existingScore) {
          dedupByKey[key] = course;
        }
        duplicatesRemoved++;
        AppLogger.warning(
          'COURSE DEDUP key=$key keepScore=${_courseCompletenessScore(dedupByKey[key]!)} removedAdId=${course.adId}',
        );
      }

      final finalCourses = dedupByKey.values.toList()
        ..sort((a, b) {
          if (a.annoId != b.annoId) return a.annoId.compareTo(b.annoId);
          return a.nome.toLowerCase().compareTo(b.nome.toLowerCase());
        });

      AppLogger.info(
        'COURSE COUNTS raw=${rawCourses.length} filtered=${filteredCourses.length} invalidDropped=$invalidCount duplicatesRemoved=$duplicatesRemoved final=${finalCourses.length}',
      );

      if (finalCourses.isEmpty) {
        throw Exception(
            'Payload corsi inconsistente: tutti i corsi ricevuti sono stati scartati (record incompleti o duplicati non validi).');
      }

      return finalCourses;
    } else if (response.statusCode == 500) {
      throw Exception(
          'Errore del SERVER durante il caricamento dei corsi dello studente');
    } else {
      throw Exception('Errore durante caricamento dei corsi dello studente');
    }
  }

  int _courseCompletenessScore(CourseInfo course) {
    int score = 0;
    if (course.nome.trim().isNotEmpty) score += 3;
    if (course.codice.trim().isNotEmpty) score += 2;
    if (course.cfu > 0) score += 2;
    if (course.annoId > 0) score += 1;
    if (course.adsceId > 0) score += 1;
    return score;
  }

  Future<StatusCourse> getStatusExam(
    User student,
    CourseInfo course, {
    required String matId,
    required String password,
  }) async {
    try {
      final String adsceId = course.adsceId.toString();
      final String userId = student.userId.toString();

      final url = Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/checkExams/$matId/$adsceId');

      final response = await http.get(url, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$password"))}',
      });

      if (response.statusCode == 200) {
        final statusExamData = jsonDecode(response.body);
        final statusCourse = StatusCourse.fromJson(statusExamData);
        return statusCourse;
      } else if (response.statusCode == 500) {
        throw Exception(
            'Errore del SERVER durante il caricamento dello status dell\'esame');
      } else {
        throw Exception('Errore durante caricamento del status esame');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<ReservationInfo>> getReservationStudents(
      User student, BuildContext context) async {
    try {
      // Salva i riferimenti al provider SUBITO, prima di qualsiasi operazione
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final selectedCareer = authProvider.selectedCareer;
      final password = authProvider.password;

      // Aggiungi questi controlli per evitare che il codice tenti di accedere a variabili null
      if (selectedCareer == null) {
        throw Exception('Nessuna carriera selezionata trovata');
      }
      if (password == null) {
        throw Exception('Password non trovata');
      }

      // Salva i valori in variabili locali
      final String matId = selectedCareer['matId'].toString();
      final String userId = student.userId.toString();
      final String userPassword = password;

      final url = Uri.parse(
          '$baseUrl/UniparthenopeApp/v1/students/getReservations/$matId');

      final response = await http.get(url, headers: {
        'Authorization':
            'Basic ${base64Encode(utf8.encode("$userId:$userPassword"))}',
      });

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body) as List<dynamic>;
        return jsonData.map((data) => ReservationInfo.fromJson(data)).toList();
      } else if (response.statusCode == 500) {
        throw Exception(
            'Errore del SERVER durante il caricamento delle prenotazioni effettuate');
      } else {
        throw Exception(
            'Errore durante caricamento delle prenotazioni effettuate dallo studente');
      }
    } catch (e) {
      // Cattura qualsiasi errore e lo rilancia
      rethrow;
    }
  }

  Future<List<LecturesInfo>> getLectures(
      User user, BuildContext context) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final selectedCareer = authProvider.selectedCareer;

    if (selectedCareer == null) {
      throw Exception('Nessuna carriera selezionata trovata');
    }

    String matId = selectedCareer['matId'].toString();
    final String password = authProvider.password!;

    final url = Uri.parse('$baseUrl/GAUniparthenope/v1/getLectures/$matId');

    final response = await http.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("${user.userId}:$password"))}',
    });

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data is List) {
        return data
            .whereType<Map<String, dynamic>>()
            .map(LecturesInfo.fromJson)
            .toList();
      }

      if (data is Map<String, dynamic>) {
        final lecturesPayload =
            data['lectures'] ?? data['data'] ?? data['items'];
        if (lecturesPayload is List) {
          return lecturesPayload
              .whereType<Map<String, dynamic>>()
              .map(LecturesInfo.fromJson)
              .toList();
        }

        if (lecturesPayload is Map<String, dynamic>) {
          return [LecturesInfo.fromJson(lecturesPayload)];
        }

        return [LecturesInfo.fromJson(data)];
      }

      return const <LecturesInfo>[];
    } else if (response.statusCode == 500) {
      throw Exception(
          'Errore del SERVER durante il caricamento delle lezioni dello studente');
    } else {
      throw Exception('Errore durante caricamento delle lezioni');
    }
  }

  Future<Map<String, dynamic>> getTaxes(
      User student, BuildContext context) async {
    final String persId = student.persId.toString();

    final String password =
        Provider.of<AuthProvider>(context, listen: false).password!;

    final url =
        Uri.parse('$baseUrl/UniparthenopeApp/v1/students/taxes/$persId');

    final response = await http.get(url, headers: {
      'Authorization':
          'Basic ${base64Encode(utf8.encode("${student.userId}:$password"))}',
    });

    if (response.statusCode == 200) {
      final allTaxes = jsonDecode(response.body);
      return allTaxes;
    } else if (response.statusCode == 500) {
      throw Exception(
          'Errore del SERVER durante il caricamento delle tasse dello studente');
    } else {
      throw Exception('\nErrore durante caricamento delle tasse studente');
    }
  }
}
