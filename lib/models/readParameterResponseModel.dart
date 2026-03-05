import 'dart:typed_data';

class ReadParameterResponse {
  int? pidId;
  String? pidName;
  String? status;
  Uint8List? dataArray;
  List<ReadParameterVariableResponse>? variables;

  ReadParameterResponse({
    this.pidId,
    this.pidName,
    this.status,
    this.dataArray,
    this.variables,
  });

  factory ReadParameterResponse.fromJson(Map<String, dynamic> json) {
    return ReadParameterResponse(
      pidId: json['pid_id'],
      pidName: json['pid_name'],
      status: json['Status'],
      // Handling byte array conversion from JSON
      dataArray: json['DataArray'] != null 
          ? Uint8List.fromList(List<int>.from(json['DataArray'])) 
          : null,
      variables: json['Variables'] != null
          ? (json['Variables'] as List)
              .map((i) => ReadParameterVariableResponse.fromJson(i))
              .toList()
          : null,
    );
  }
}

class ReadParameterVariableResponse {
  int? pidNumber;
  String? pidName;
  String? responseValue; // This is the final string (e.g., "850 RPM" or "12.5 V")

  ReadParameterVariableResponse({
    this.pidNumber,
    this.pidName,
    this.responseValue,
  });

  factory ReadParameterVariableResponse.fromJson(Map<String, dynamic> json) {
    return ReadParameterVariableResponse(
      pidNumber: json['pidNumber'],
      pidName: json['pidName'],
      responseValue: json['responseValue'],
    );
  }
}

class ReadParameterResponseIvn {
  String? status;
  String? pidName;
  String? responseValue;
  String? unit;

  ReadParameterResponseIvn({
    this.status,
    this.pidName,
    this.responseValue,
    this.unit,
  });

  factory ReadParameterResponseIvn.fromJson(Map<String, dynamic> json) {
    return ReadParameterResponseIvn(
      status: json['Status'],
      pidName: json['pidName'],
      responseValue: json['responseValue'],
      unit: json['Unit'],
    );
  }
}