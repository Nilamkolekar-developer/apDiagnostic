import 'package:ap_diagnostic/enum/readParameters.dart';


class ReadParameterPID {
  int? pidId;
  String? pid; // The Hex PID (e.g., "F190" or "010C")
  int? totalLen;
  List<PidVariable>? variables;

  ReadParameterPID({this.pidId, this.pid, this.totalLen, this.variables});

  factory ReadParameterPID.fromJson(Map<String, dynamic> json) {
    return ReadParameterPID(
      pidId: json['pid_id'],
      pid: json['pid'],
      totalLen: json['totalLen'],
      variables: json['variables'] != null
          ? (json['variables'] as List).map((i) => PidVariable.fromJson(i)).toList()
          : null,
    );
  }
}

class PidVariable {
  int? totalBytes;
  int? startByte;
  int? noOfBytes;
  bool isBitcoded;
  int? startBit;
  int? noofBits;
  String? datatype;
  double? resolution;
  double? offset;
  int? pidNumber;
  String? pidName;
  ReadParameterIndex readParameterIndex;
  List<SelectedParameterMessage>? messages;

  PidVariable({
    this.totalBytes,
    this.startByte,
    this.noOfBytes,
    this.isBitcoded = false,
    this.startBit,
    this.noofBits,
    this.datatype,
    this.resolution,
    this.offset,
    this.pidNumber,
    this.pidName,
    this.readParameterIndex = ReadParameterIndex.uds,
    this.messages,
  });

  factory PidVariable.fromJson(Map<String, dynamic> json) {
    return PidVariable(
      totalBytes: json['totalBytes'],
      startByte: json['startByte'],
      noOfBytes: json['noOfBytes'],
      isBitcoded: json['IsBitcoded'] ?? false,
      startBit: json['startBit'],
      noofBits: json['noofBits'],
      datatype: json['datatype'],
      resolution: (json['resolution'] as num?)?.toDouble(),
      offset: (json['offset'] as num?)?.toDouble(),
      pidNumber: json['pidNumber'],
      pidName: json['pidName'],
      readParameterIndex: ReadParameterIndex.values.firstWhere(
        (e) => e.index == json['readParameterIndex'],
        orElse: () => ReadParameterIndex.uds,
      ),
      messages: json['messages'] != null
          ? (json['messages'] as List).map((i) => SelectedParameterMessage.fromJson(i)).toList()
          : null,
    );
  }
}

class SelectedParameterMessage {
  String? code;
  String? message;

  SelectedParameterMessage({this.code, this.message});

  factory SelectedParameterMessage.fromJson(Map<String, dynamic> json) {
    return SelectedParameterMessage(
      code: json['code'],
      message: json['message'],
    );
  }
}

class PIDFrameId {
  String? frameId;
  String? pidDescription;
  String? startByte;
  String? byte;
  String? bitCoded;
  String? startBit;
  String? noOfBits;
  String? resolution;
  String? offset;
  String? unit;
  String? endian;
  String? numType;
  List<FrameOfPidMessage>? frameOfPidMessage;

  PIDFrameId({
    this.frameId, this.pidDescription, this.startByte, this.byte,
    this.bitCoded, this.startBit, this.noOfBits, this.resolution,
    this.offset, this.unit, this.endian, this.numType, this.frameOfPidMessage,
  });

  factory PIDFrameId.fromJson(Map<String, dynamic> json) {
    return PIDFrameId(
      frameId: json['FramID'],
      pidDescription: json['pid_description'],
      startByte: json['start_byte'],
      byte: json['byte'],
      bitCoded: json['bit_coded'],
      startBit: json['start_bit'],
      noOfBits: json['no_of_bits'],
      resolution: json['resolution'],
      offset: json['offset'],
      unit: json['unit'],
      endian: json['endian'],
      numType: json['num_type'],
      frameOfPidMessage: json['frame_of_pid_message'] != null
          ? (json['frame_of_pid_message'] as List).map((i) => FrameOfPidMessage.fromJson(i)).toList()
          : null,
    );
  }
}

class FrameOfPidMessage {
  String? code;
  String? message;

  FrameOfPidMessage({this.code, this.message});

  factory FrameOfPidMessage.fromJson(Map<String, dynamic> json) {
    return FrameOfPidMessage(
      code: json['code'],
      message: json['message'],
    );
  }
}