import 'dart:typed_data';
import 'package:ap_diagnostic/enum/seedkeyIndexType.dart';
import 'package:ap_diagnostic/enum/writeParameter.dart';
import 'package:ap_diagnostic/helper/extensions.dart';

class WriteParameterPID {
  WriteParameterIndex? writePamIndex;
  SeedKeyIndexType? seedKeyIndex;
  String? ioCtrlPid;   // For Service 0x2F
  String? writePid;    // For Service 0x2E
  int? writeInputSize;
  int? writeParaNo;
  int? writeParaName;
  Uint8List? writeInput;
  String? readParameterPidDataType;
  String? pid;
  int? totalLen;
  int? totalBytes;
  int? startByte;
  int? noOfBytes;
  bool isBitcoded;
  int? startBit;
  int? noofBits;
  String? datatype;
  double? resolution;
  double? offset;
  String? unit;
  String? pidName;
  List<VariantDataList>? variantList;

  WriteParameterPID({
    this.writePamIndex,
    this.seedKeyIndex,
    this.ioCtrlPid,
    this.writePid,
    this.writeInputSize,
    this.writeParaNo,
    this.writeParaName,
    this.writeInput,
    this.readParameterPidDataType,
    this.pid,
    this.totalLen,
    this.totalBytes,
    this.startByte,
    this.noOfBytes,
    this.isBitcoded = false,
    this.startBit,
    this.noofBits,
    this.datatype,
    this.resolution,
    this.offset,
    this.unit,
    this.pidName,
    this.variantList,
  });

 factory WriteParameterPID.fromJson(Map<String, dynamic> json) {
    return WriteParameterPID(
      writePamIndex: WriteParameterIndex.values.safeElementAt(json['writepamindex']),
      seedKeyIndex: SeedKeyIndexType.values.safeElementAt(json['seedkeyindex']),
      ioCtrlPid: json['io_ctrl_pid'],
      writePid: json['write_pid'],
      writeInputSize: json['writeinput_size'],
      writeParaNo: json['writeparano'],
      writeParaName: json['writeparaName'],
      writeInput: json['writeinput'] != null ? Uint8List.fromList(List<int>.from(json['writeinput'])) : null,
      readParameterPidDataType: json['ReadParameterPID_DataType'],
      pid: json['pid'],
      totalLen: json['totalLen'],
      totalBytes: json['totalBytes'],
      startByte: json['startByte'],
      noOfBytes: json['noOfBytes'],
      isBitcoded: json['IsBitcoded'] ?? false,
      startBit: json['startBit'],
      noofBits: json['noofBits'],
      datatype: json['datatype'],
      resolution: (json['resolution'] as num?)?.toDouble(),
      offset: (json['offset'] as num?)?.toDouble(),
      unit: json['unit'],
      pidName: json['pidName'],
      variantList: json['variantList'] != null
          ? (json['variantList'] as List).map((i) => VariantDataList.fromJson(i)).toList()
          : null,
    );
  }}

class VariantDataList {
  int? pidId;
  String? pidName;
  int? startByte;
  int? noOfBytes;
  bool isBitcoded;
  int? startBit;
  int? noofBits;
  String? datatype;
  double? resolution;
  double? offset;
  String? unit;

  VariantDataList({
    this.pidId, this.pidName, this.startByte, this.noOfBytes,
    this.isBitcoded = false, this.startBit, this.noofBits,
    this.datatype, this.resolution, this.offset, this.unit,
  });

  factory VariantDataList.fromJson(Map<String, dynamic> json) {
    return VariantDataList(
      pidId: json['pid_id'],
      pidName: json['pid_name'],
      startByte: json['startByte'],
      noOfBytes: json['noOfBytes'],
      isBitcoded: json['IsBitcoded'] ?? false,
      resolution: (json['resolution'] as num?)?.toDouble(),
      offset: (json['offset'] as num?)?.toDouble(),
      unit: json['unit'],
    );
  }
}