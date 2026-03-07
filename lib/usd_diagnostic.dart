import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'package:ap_diagnostic/enum/readDTCIndex.dart';
import 'package:ap_diagnostic/models/flashingMtrixModel.dart';
import 'package:ap_diagnostic/models/freezeFrameModel.dart';
import 'package:ap_diagnostic/models/loopModel.dart';
import 'package:ap_diagnostic/models/readDtcResponseModel.dart';
import 'package:ap_diagnostic/models/readParameterPIDModel.dart';
import 'package:ap_diagnostic/models/readParameterResponseModel.dart';
import 'package:ap_diagnostic/models/writeParameterPIDModel.dart';
import 'package:ap_diagnostic/models/writeParameterResponse.dart';
import 'package:ap_diagnostic/structure/flash_structures.dart';
import 'package:convert/convert.dart';
import 'package:ap_diagnostic/enum/writeParameter.dart';
import 'package:ap_diagnostic/enum/seedkeyIndexType.dart';
import 'package:ap_dongle_comm/utils/model/responseArrayStatusModel.dart';
import 'package:flutter/foundation.dart';

class UDSDiagnostic {
  final dynamic _dongleComm; 
   dynamic _calculateSeedKey;

  UDSDiagnostic(this._dongleComm, dynamic seedKeyCalculator) {
    _calculateSeedKey = seedKeyCalculator;
   
  }
  set calculateSeedKey(dynamic value) => _calculateSeedKey = value; 

  // Future<ResponseArrayStatus?> enterExtendedSession(
  //     WriteParameterIndex writeParameterIndex, SeedKeyIndexType seedKeyIndex) async {
    
  //   ResponseArrayStatus? response;

  //   try {
  //     int diagnosticsMode = 0x03;
  //     int getSeedIndex = 0x00;

  //     // 1. Determine Seed Index based on WriteParameter
  //     if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
  //       getSeedIndex = 0x09;
  //     } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102) {
  //       getSeedIndex = 0x01;
  //     } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
  //       getSeedIndex = 0x0B;
  //     } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
  //       getSeedIndex = 0x03;
  //     } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
  //       getSeedIndex = 0x05;
  //     }

  //     // 2. Send Start Diagnostic Session (0x10)
  //     // We convert [0x10, 0x03] to "1003"
  //     Uint8List txFrame = Uint8List.fromList([0x10, diagnosticsMode]);
  //     response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));

  //     if (response?.ecuResponseStatus == "NOERROR") {
        
  //       // 3. Request Seed (0x27)
  //       txFrame = Uint8List.fromList([0x27, getSeedIndex]);
  //       response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));
  //       String? status = response?.ecuResponseStatus;

  //       // 4. Handle Security Delay (Busy ECU)
  //       while (status == "ECUERROR REQUIREDTIMEDELAYNOTEXPIRED") {
  //         await Future.delayed(const Duration(milliseconds: 300));
  //         response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));
  //         status = response?.ecuResponseStatus;
  //       }

  //       if (status == "NOERROR" && response?.actualDataBytes != null) {
  //         Uint8List rxArray = response!.actualDataBytes!;
          
  //         // In UDS, Seed starts from index 2 (after 0x67 and Sub-function)
  //         Uint8List seedArray = rxArray.sublist(2);

  //         // 5. Calculate Key
  //         // Note: Adjust your SeedKeyCalculator.calculate to return a result containing keyBytes
  //         var keyResult = _calculateSeedKey.calculate(
  //           seedKeyIndex: seedKeyIndex, 
  //           seed: seedArray
  //         );

  //         // 6. Send Key
  //         List<int> keyTxList = [0x27, getSeedIndex + 1];
  //         keyTxList.addAll(keyResult.keyBytes);
  //         Uint8List keyTxFrame = Uint8List.fromList(keyTxList);

  //         response = await _dongleComm.CAN_TxRx(keyTxFrame.length, hex.encode(keyTxFrame));

  //         // 7. Special condition for all-zero seeds
  //         if (seedArray.every((b) => b == 0)) {
  //           response?.ecuResponseStatus = "NOERROR";
  //         }
  //       }
  //     }
  //     return response;

  //   } catch (e) {
  //     print("UDS Error: $e");
  //     return null;
  //   }
  // }

  Future<ResponseArrayStatus?> enterExtendedSession(
    WriteParameterIndex writeParameterIndex, SeedKeyIndexType seedKeyIndex) async {
  
  ResponseArrayStatus? response;

  try {
    int diagnosticsMode = 0x03;
    int getSeedIndex = 0x00;

    // 1. Determine Seed Index
    if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
      getSeedIndex = 0x09;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102) {
      getSeedIndex = 0x01;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
      getSeedIndex = 0x0B;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
      getSeedIndex = 0x03;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
      getSeedIndex = 0x05;
    }

    // 2. Send Start Diagnostic Session
    Uint8List txFrame = Uint8List.fromList([0x10, diagnosticsMode]);
    response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));

    if (response?.ecuResponseStatus == "NOERROR") {
      
      // 3. Request Seed
      txFrame = Uint8List.fromList([0x27, getSeedIndex]);
      response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));
      String? status = response?.ecuResponseStatus;

      // 4. Handle Security Delay
      while (status == "ECUERROR REQUIREDTIMEDELAYNOTEXPIRED") {
        await Future.delayed(const Duration(milliseconds: 300));
        response = await _dongleComm.CAN_TxRx(txFrame.length, hex.encode(txFrame));
        status = response?.ecuResponseStatus;
      }

      // --- LOGIC FIX START ---
      if (response?.actualDataBytes != null && response!.actualDataBytes!.length >= 2) {
        Uint8List rxArray = response.actualDataBytes!;
        Uint8List seedArray = rxArray.sublist(2);
        
        // Determine if we have a special bypass condition
        bool isAllZeroSeed = seedArray.isNotEmpty && seedArray.every((b) => b == 0);

        // Proceed if either status is NOERROR OR it's an all-zero seed
        if (status == "NOERROR" || isAllZeroSeed) {
          
          // 5. Calculate Key
          var keyResult = _calculateSeedKey.calculate(
            seedKeyIndex: seedKeyIndex, 
            seed: seedArray
          );

          // 6. Send Key
          List<int> keyTxList = [0x27, getSeedIndex + 1];
          keyTxList.addAll(keyResult.keyBytes);
          Uint8List keyTxFrame = Uint8List.fromList(keyTxList);

          response = await _dongleComm.CAN_TxRx(keyTxFrame.length, hex.encode(keyTxFrame));

          // 7. Special condition: If seed was all zeros, force return as NOERROR
          if (isAllZeroSeed) {
            response?.ecuResponseStatus = "NOERROR";
          }
        }
      }
      // --- LOGIC FIX END ---
    }
    return response;

  } catch (e) {
    print("UDS Error: $e");
    return null;
  }
}

  Future<ReadDtcResponseModel> readDTC(ReadDtcIndex readDtcIndex) async {
  List<List<String>> dtcList = [];
  String returnStatus = "";
  
  // 1. UDS & KWP Logic (Service 19 02)
  if (readDtcIndex == ReadDtcIndex.KWP_2BYTE_DTC || 
      readDtcIndex == ReadDtcIndex.UDS_2BYTE12_DTC || 
      readDtcIndex == ReadDtcIndex.UDS_2BYTE13_DTC || 
      readDtcIndex == ReadDtcIndex.UDS_3BYTE_DTC) {
    
    var response = await _dongleComm.CAN_TxRx(3, "1902FF");
    
    if (response.ecuResponseStatus == "NOERROR" && response.actualDataBytes != null) {
      returnStatus = "NO_ERROR";
      Uint8List rxArray = response.actualDataBytes!;
      
      // Each DTC in UDS is 4 bytes (3 bytes code + 1 byte status)
      int noOfDtc = ((rxArray.length - 3) / 4).floor();
      int startIndex = 3;

      for (int i = 0; i < noOfDtc; i++) {
        // Parse DTC Prefix (P, C, B, U)
        int typeBits = (rxArray[startIndex] & 0xC0) >> 6;
        String dtcType = _getDtcPrefix(typeBits);

        // Parse Status
        String statusLabel = (rxArray[startIndex + 3] & 0x01 == 0x01) ? "Active" : "Inactive";

        // Construct DTC Code based on Index Type
        String code = "";
        String byte0 = (rxArray[startIndex] & 0x3F).toRadixString(16).padLeft(2, '0').toUpperCase();
        String byte1 = rxArray[startIndex + 1].toRadixString(16).padLeft(2, '0').toUpperCase();
        String byte2 = rxArray[startIndex + 2].toRadixString(16).padLeft(2, '0').toUpperCase();

        if (readDtcIndex == ReadDtcIndex.UDS_3BYTE_DTC) {
          code = "$dtcType$byte0$byte1-$byte2";
        } else if (readDtcIndex == ReadDtcIndex.UDS_2BYTE13_DTC) {
          code = "$dtcType$byte0$byte2";
        } else {
          // Default for 2-byte variants
          code = "$dtcType$byte0$byte1";
        }

        dtcList.add([code, statusLabel]);
        startIndex += 4;
      }
    } else {
      returnStatus = response.ecuResponseStatus ?? "ERROR";
    }
  } 
  
  // 2. Generic OBD Logic (Service 03 and 07)
  else if (readDtcIndex == ReadDtcIndex.GENERIC_OBD) {
    var resp03 = await _dongleComm.CAN_TxRx(1, "03");
    var resp07 = await _dongleComm.CAN_TxRx(1, "07");

    if (resp03.ecuResponseStatus == "NOERROR" && resp07.ecuResponseStatus == "NOERROR") {
      returnStatus = "NO_ERROR";
      
      // Process Mode 03 (Confirmed DTCs)
      _processObdCodes(resp03.actualDataBytes, dtcList, "Current");
      // Process Mode 07 (Pending DTCs)
      _processObdCodes(resp07.actualDataBytes, dtcList, "Pending");
    } else {
      returnStatus = "OBD_FETCH_ERROR";
    }
  }

  return ReadDtcResponseModel(
    dtcs: dtcList,
    status: returnStatus,
  );
}

/// Helper to get P, C, B, U prefix
String _getDtcPrefix(int bits) {
  switch (bits) {
    case 0x00: return "P";
    case 0x01: return "C";
    case 0x02: return "B";
    case 0x03: return "U";
    default: return "Unknown";
  }
}

/// Helper to process OBD Mode 03/07 bytes
void _processObdCodes(Uint8List? data, List<List<String>> list, String typeLabel) {
  if (data == null || data.length < 2) return;
  
  int count = data[1]; // Typically second byte is count in OBD
  for (int i = 0; i < count; i++) {
    int idx = (i * 2) + 2;
    if (idx + 1 >= data.length) break;

    int typeBits = (data[idx] & 0xC0) >> 6;
    String prefix = _getDtcPrefix(typeBits);
    String b1 = (data[idx] & 0x3F).toRadixString(16).padLeft(2, '0').toUpperCase();
    String b2 = data[idx + 1].toRadixString(16).padLeft(2, '0').toUpperCase();
    
    list.add(["$prefix$b1$b2", typeLabel]);
  }
}


Future<String> getFreezeFrameDtcCode() async {
  try {
    String dtcCode = "";
    
    // Service 02, PID 02, Sequence 00
    var response = await _dongleComm.CAN_TxRx(3, "020200");

    if (response != null && 
        response.ecuResponseStatus == "NOERROR" && 
        response.actualDataBytes != null && 
        response.actualDataBytes!.isNotEmpty) {
      
      Uint8List rxArray = response.actualDataBytes!;

      // 1. Get the Prefix (P, C, B, U)
      // OBD II standard: high 2 bits of the first DTC byte
      int statusFlag = rxArray[3] >> 6;
      switch (statusFlag) {
        case 0:
          dtcCode = "P";
          break;
        case 1:
          dtcCode = "C";
          break;
        case 2:
          dtcCode = "B";
          break;
        case 3:
          dtcCode = "U";
          break;
        default:
          dtcCode = "";
      }

      // 2. Get the 4-digit code number
      // Mask the first 2 bits (prefix) and combine with the next byte
      int codeNumber = (rxArray[3] & 0x3F) << 8 | rxArray[4];

      // 3. Format as Hex and Pad
      // .toRadixString(16) converts to hex, padLeft(4, '0') ensures 4 digits
      dtcCode += codeNumber.toRadixString(16).padLeft(4, '0').toUpperCase();
      
      return dtcCode;
    } else {
      return "";
    }
  } catch (e) {
    return "";
  }
}
// Variable declaration (using the corrected class name)
ClearDtcIndex selectedClearIndex = ClearDtcIndex.uds4Bytes;

Future<dynamic> clearDTC(ClearDtcIndex clearIndex) async {
  dynamic responseBytes;

  try {
    // Note: Enum values must match the definition exactly (case-sensitive)
    if (clearIndex == ClearDtcIndex.uds4Bytes) {
      var frameLength = 4;
      responseBytes = await _dongleComm.CAN_TxRx(frameLength, "14FFFFFF");
    } 
    else if (clearIndex == ClearDtcIndex.uds3Bytes) {
      var frameLength = 3;
      responseBytes = await _dongleComm.CAN_TxRx(frameLength, "14FFFF");
    } 
    else if (clearIndex == ClearDtcIndex.genericObd) {
      var frameLength = 1;
      responseBytes = await _dongleComm.CAN_TxRx(frameLength, "04");
    } 
    else if (clearIndex == ClearDtcIndex.kwpPrimitive) {
      var frameLength = 1;
      responseBytes = await _dongleComm.CAN_TxRx(frameLength, "14");
    }
  } catch (e) {
    print("Error clearing DTC: $e");
    return null;
  }

  return responseBytes;
}


  Future<FreezeFrameResponseModel> getFreezeFrame(
      String dtcCode, FreezeFrameModel freezeFrameConfig) async {
    
    FreezeFrameResponseModel responseModel = FreezeFrameResponseModel();
    List<FreezeFrame> dummyList = [];
    
    try {
      // 1. Clean the DTC Code
      String completeCode = dtcCode.replaceAll('-', '');
      
      // 2. Identify DTC Type Bits
      int dtcTypeBits = 0;
      String prefix = completeCode[0].toUpperCase();
      if (prefix == 'P') dtcTypeBits = 0x00;
      else if (prefix == 'C') dtcTypeBits = 0x01;
      else if (prefix == 'B') dtcTypeBits = 0x02;
      else if (prefix == 'U') dtcTypeBits = 0x03;

      // 3. Remove prefix and convert Hex string to Bytes
      // completeCode.substring(1) is equivalent to completeCode.Remove(0,1)
      Uint8List frame = Uint8List.fromList(hex.decode(completeCode.substring(1)));

      // 4. Apply DTC type bits to the first byte
      frame[0] = (frame[0] | (dtcTypeBits << 6));

      // 5. Send Service 19 04 Request
      // Request format: [Service][Sub-function][DTC High][DTC Mid][DTC Low][RecordNumber]
      String requestHex = "1904${hex.encode(frame)}FF";
      var response = await _dongleComm.CAN_TxRx(frame.length + 3, requestHex);

      if (response != null) {
        String? status = response.ecuResponseStatus;

        if (status == null || status.isEmpty) {
          responseModel.status = "Status not found.";
        } 
        else if (status == "NOERROR") {
          Uint8List? actualData = response.actualDataBytes;
          int index = 8; // Starting index after headers

         if (actualData != null && actualData.isNotEmpty) {
  for (var item in freezeFrameConfig.freezeFrameCode ?? []) {
    FreezeFrame freeze = FreezeFrame(code: item.code);
    
    try {
      int itemCode = int.parse(item.code ?? "0", radix: 16);
      int highByte = (itemCode >> 8) & 0xFF;
      int lowByte = itemCode & 0xFF;

      bool found = false;

      void search(int startIdx) {
        // Safe check: data.length - 1 to prevent index + 1 crash
        for (int i = startIdx; i < actualData.length - 1; i++) {
          if (actualData[i] == highByte && actualData[i + 1] == lowByte) {
            freeze.value = getFreezeValue(response, item, i);
            index = i; 
            found = true;
            break;
          }
        }
      }

      search(index);
      if (!found) search(0);

    } catch (e) {
      freeze.value = "Exception";
    }

    // The Fix: Ensure the addition result remains an int
    int lengthVal = (item.length ?? 0).toInt();
    index += 2 + lengthVal;
    
    dummyList.add(freeze);
  }
}
          responseModel.status = status;
          responseModel.dtcs = dummyList;
        } 
        else {
          responseModel.status = status;
        }
      } 
      else {
        responseModel.status = "Status not found.";
      }
    } catch (ex) {
      responseModel.status = ex.toString();
    }
    
    return responseModel;
  }

String getFreezeValue(dynamic responseBytes, FreezeFrameCode item, int index) {
  String retValue = "";
  Uint8List actualData = responseBytes.actualDataBytes;

  // 1. Reconstruct the Received Code (2 bytes)
  // Standard UDS/OBD DID is usually Big Endian
  int receivedCode = (actualData[index] << 8) | actualData[index + 1];
  
  // 2. Parse Item Code from Hex String
  int itemCode = int.parse(item.code ?? "0", radix: 16);

  if (receivedCode == itemCode) {
    int len = (item.length ?? 0).toInt();
    
    // Safety check for array bounds
    if (index + 2 + len > actualData.length) return "NA";

    // 3. Extract the value bytes
    Uint8List valueBytes = actualData.sublist(index + 2, index + 2 + len);

    if (item.messageType == "CONTINUOUS") {
      if (len <= 4) {
        int unsignedPidValue = 0;

        // 4. Convert Bytes to Unsigned Integer
        // We use ByteData to handle variable lengths (1-4 bytes)
        ByteData bData = ByteData(4); // Create a 4-byte buffer
        
        // Copy existing bytes into the buffer (handling Endianness)
        // C# used Array.Reverse + ToUInt32 (Little Endian conversion)
        // Here we'll manually pack it or use ByteData
        for (int i = 0; i < valueBytes.length; i++) {
          // Replicating your logic: padding to 4 bytes and treating as Little Endian
          bData.setUint8(i, valueBytes[i]);
        }
        
        // Read as 32-bit Little Endian (matching BitConverter.ToUInt32 + Reverse)
        unsignedPidValue = bData.getUint32(0, Endian.little);

        // 5. Apply Scaling (Formula: Value * Resolution + Offset)
        double resolution = item.resolution ?? 1.0;
        double offset = item.offset ?? 0.0;
        double floatPidValue = (unsignedPidValue * resolution) + offset;

        // 6. Format to 3 decimal places (Equivalent to C# "0.###")
        // toStringAsFixed produces a string, replace trailing zeros if needed
        retValue = floatPidValue.toStringAsFixed(3)
            .replaceAll(RegExp(r'([.]*0+)(?!.*\d)'), ""); 
            
        if (retValue.endsWith(".")) {
          retValue = retValue.substring(0, retValue.length - 1);
        }
      } else {
        // Handle lengths > 4 if needed
        retValue = "Length Error";
      }
    } else {
      // Handle NON-CONTINUOUS / STATE values (e.g., bitcoded)
      retValue = valueBytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    }
  } else {
    retValue = "NA";
  }

  return retValue;
}

Future<List<String>?> genericOBDSupportedPidList() async {
  try {
    List<String> supportedPids = [];

    // Mode 01 PID support is usually checked in increments of 0x20 (32 pids)
    // 0100, 0120, 0140, etc.
    // Note: your C# loop goes up to 0x0C, checking 0100 through 010B. 
    // Standard OBD II usually checks 0x00, 0x20, 0x40... in steps of 32.
    for (int i = 0; i < 0x0C; i++) {
      var frameLength = 2;
      String pidHex = i.toRadixString(16).padLeft(2, '0').toUpperCase();
      
      var response = await _dongleComm.CAN_TxRx(frameLength, "01$pidHex");

      if (response != null && 
          response.ecuResponseStatus == "NOERROR" && 
          response.actualDataBytes != null &&
          response.actualDataBytes!.isNotEmpty &&
          response.actualDataBytes![0] == 0x41) { // 0x41 is Mode 01 Positive Response
        
        Uint8List data = response.actualDataBytes!;
        int len = data.length;
        int cmpresp = 0;

        // Reconstructing the 32-bit bitmask from variable response lengths
        if (len == 2) {
          /* Do Nothing */
        } else if (len == 3) {
          cmpresp = (data[2] << 24) & 0xFF000000;
        } else if (len == 4) {
          cmpresp = ((data[2] << 24) | (data[3] << 16)) & 0xFFFF0000;
        } else if (len == 5) {
          cmpresp = ((data[2] << 24) | (data[3] << 16) | (data[4] << 8)) & 0xFFFFFF00;
        } else if (len >= 6) {
          cmpresp = (data[2] << 24) | (data[3] << 16) | (data[4] << 8) | data[5];
        }

        // Bit 31 (MSB) represents PID + 0x01
        // Bit 0 (LSB) represents PID + 0x20 (which indicates if next block is supported)
        for (int j = 31; j >= 0; j--) {
          // Check if bit is set
          if ((cmpresp & (1 << j)) != 0) {
            // Calculate actual PID number
            // offset is based on the block i (0x00, 0x20, etc)
            int pidNum = (i * 32) + (32 - j);
            supportedPids.add("01${pidNum.toRadixString(16).padLeft(2, '0').toUpperCase()}");
          }
        }
      }
    }

    return supportedPids.isEmpty ? null : supportedPids;
  } catch (ex) {
    print("Error getting supported PIDs: $ex");
    return null;
  }
}


Future<List<ReadParameterResponse>> readParameters(
    int noOFParameters, List<ReadParameterPID> readParameterCollection) async {
  
  List<ReadParameterResponse> databyteArray = [];

  for (var pidItem in readParameterCollection) {
    // Fix: Ensure pid is not null and handle integer division
    String currentPid = pidItem.pid ?? "";
    int frameLength = currentPid.length ~/ 2; 
    String dataValue = "";

    // Send command to ECU
    var pidResponse = await _dongleComm.CAN_TxRx(frameLength, currentPid);

    try {
      if (pidResponse.ecuResponseStatus == "NOERROR") {
        Uint8List rxArray = pidResponse.actualDataBytes ?? Uint8List(0);
        int txFrameLen = frameLength;

        List<ReadParameterVariableResponse> variableResponses = [];

        for (var currentVar in pidItem.variables ?? []) {
          // Fix: Extract non-nullable values once at the start
          int vNoOfBytes = currentVar.noOfBytes ?? 0;
          int vStartByte = currentVar.startByte ?? 0;
          double vResolution = currentVar.resolution ?? 1.0;
          double vOffset = currentVar.offset ?? 0.0;
          int vNoOfBits = currentVar.noofBits ?? 0;
          int vStartBit = currentVar.startBit ?? 0;

          // --- CONTINUOUS / ENUMERATED ---
          if (currentVar.datatype == "CONTINUOUS" || currentVar.datatype == "ENUMERATED") {
            int unsignedPidIntValue = 0;
            
            for (int j = 0; j < vNoOfBytes; j++) {
              int byteIdx = vStartByte + txFrameLen - 1 + j;
              if (byteIdx < rxArray.length) {
                unsignedPidIntValue |= (rxArray[byteIdx] << ((vNoOfBytes - 1 - j) * 8));
              }
            }

            // Bitcoded Masking Logic
           // --- LOCATE THIS BLOCK ---
if (currentVar.isBitcoded == true) {
  // OLD LOGIC (MSB 0):
  // int totalBits = vNoOfBytes * 8;
  // int shift = totalBits - vNoOfBits - vStartBit + 1;

  // NEW LOGIC (LSB 0):
  // Simply shift by the start bit index provided in your config
  int shift = vStartBit; 
  
  int mask = (pow(2, vNoOfBits).toInt()) - 1;
  unsignedPidIntValue = (unsignedPidIntValue >> shift) & mask;
}

            double floatPidValue = 0.0;
            if (currentVar.readParameterIndex == "UDS_2S_COMPLIMENT" && vOffset == 1.0) {
              floatPidValue = unsignedPidIntValue.toDouble() * vResolution;
            } else {
              floatPidValue = (unsignedPidIntValue * vResolution) + vOffset;
            }

            if (currentVar.datatype == "ENUMERATED") {
              dataValue = unsignedPidIntValue.toString();
              for (var msg in currentVar.messages ?? []) {
                if (int.tryParse(msg.code ?? "") == unsignedPidIntValue) {
                  dataValue = msg.message ?? "";
                  break;
                }
              }
            } else {
              // Standard scaling output
              dataValue = floatPidValue.toStringAsFixed(3).replaceAll(RegExp(r'([.]*0+)(?!.*\d)'), "");
              if (dataValue.endsWith(".")) dataValue = dataValue.substring(0, dataValue.length - 1);
            }
          }

          // --- ASCII ---
          else if (currentVar.datatype == "ASCII") {
            int start = vStartByte + txFrameLen - 1;
            if (start + vNoOfBytes <= rxArray.length) {
              Uint8List sub = rxArray.sublist(start, start + vNoOfBytes);
              dataValue = String.fromCharCodes(sub).replaceAll("\x00", "").trim();
            }
          }

          // --- BCD / HEX ---
          else if (currentVar.datatype == "BCD" || currentVar.datatype == "HEX") {
            int start = vStartByte + txFrameLen - 1;
            if (start + vNoOfBytes <= rxArray.length) {
              Uint8List sub = rxArray.sublist(start, start + vNoOfBytes);
              dataValue = hex.encode(sub).toUpperCase();
            }
          }

          // --- IQA DECODING ---
          else if (currentVar.datatype == "IQA") {
            const iqaLookup = "ABCDEFGHIKLMNOPRSTUVWXYZ12345678";
            // Logic assumes 8 bytes per injector, offset by index k
            int k = pidItem.variables!.indexOf(currentVar);
            int start = 3 + (k * 8); 
            if (start + 5 <= rxArray.length) {
              List<int> y = [
                (rxArray[start] & 0xF8) >> 3,
                (((rxArray[start] & 0x07) << 8 | rxArray[start + 1] & 0xC0) >> 6) & 0x1F,
                (rxArray[start + 1] & 0x3E) >> 1,
                (((rxArray[start + 1] & 0x01) << 8 | rxArray[start + 2] & 0xF0) >> 4) & 0x1F,
                (((rxArray[start + 2] & 0x0F) << 8 | rxArray[start + 3] & 0x80) >> 7) & 0x1F,
                (rxArray[start + 3] & 0x7C) >> 2,
                (rxArray[start + 4] & 0xF8) >> 3
              ];
              dataValue = y.map((idx) => iqaLookup[idx]).join();
            }
          }

          variableResponses.add(ReadParameterVariableResponse(
            pidName: currentVar.pidName ?? "",
            pidNumber: currentVar.pidNumber ?? 0,
            responseValue: dataValue,
          ));
        }

        databyteArray.add(ReadParameterResponse(
          pidId: pidItem.pidId ?? 0,
          status: "NOERROR",
          dataArray: rxArray,
          pidName: currentPid,
          variables: variableResponses,
        ));
      } else {
        // Handle ECU Error Response
        databyteArray.add(ReadParameterResponse(
          status: pidResponse.ecuResponseStatus ?? "ERROR",
          pidId: pidItem.pidId ?? 0,
          pidName: currentPid,
          variables: [],
        ));
      }
    } catch (e) {
      databyteArray.add(ReadParameterResponse(
        status: "Exception: ${e.toString()}",
        pidName: currentPid,
        pidId: pidItem.pidId ?? 0,
      ));
    }
  }
  return databyteArray;
}

Future<List<ReadParameterResponseIvn>> ivnReadParameters(
    int noOFParameters, List<PIDFrameId> readParameterCollection) async {
  
  List<ReadParameterResponseIvn> databyteArray = [];

  try {
    for (var item in readParameterCollection) {
      String dataValue = "";
      
      // 1. Request the specific IVN Frame from the hardware
      // item.frameId maps to 'FramID' from your JSON
      var getivnframe = await _dongleComm.CAN_IVNRxFrame(item.framID ?? "");

      if (getivnframe.ecuResponseStatus == "NOERROR") {
        Uint8List rxArray = Uint8List.fromList(getivnframe.actualFrameBytes ?? []);
        
        // 2. Safely parse configuration from String to Numeric
        String pidType = (item.numType ?? "").toUpperCase(); // e.g., SIGNED/UNSIGNED
        // ignore: unused_local_variable
        String msgType = (item.bitCoded == "1") ? "CONTINUOUS" : "NORMAL"; 
        
        int startByte = int.tryParse(item.startByte ?? "1") ?? 1;
        int noOfBytes = int.tryParse(item.byte ?? "0") ?? 0;
        double resolution = double.tryParse(item.resolution ?? "1.0") ?? 1.0;
        double offset = double.tryParse(item.offset ?? "0.0") ?? 0.0;
        bool isLittleEndian = (item.endian ?? "").toUpperCase().contains("LITTLE");

        // --- 3. HANDLE ENDIANNESS & BYTE EXTRACTION ---
        int startIdx = startByte - 1;
        if (startIdx + noOfBytes > rxArray.length) continue; // Safety check

        Uint8List pidBytes = rxArray.sublist(startIdx, startIdx + noOfBytes);
        
        if (isLittleEndian) {
          pidBytes = Uint8List.fromList(pidBytes.reversed.toList());
        }

        // --- 4. DECODE LOGIC ---
        // We use 'unsignedIntValue' as the base for math
        int unsignedIntValue = 0;
        for (int l = 0; l < noOfBytes; l++) {
          unsignedIntValue |= (pidBytes[l] << ((noOfBytes - 1 - l) * 8));
        }

        // Bit-coded masking
        if (item.bitCoded == "1") {
          int sBit = int.tryParse(item.startBit ?? "0") ?? 0;
          int nBits = int.tryParse(item.noOfBits ?? "0") ?? 0;
          
          if (noOfBytes == 1) {
            int mask = 0;
            for (int x = 0; x < nBits; x++) {
              mask |= (1 << (8 - (sBit + x)));
            }
            unsignedIntValue = (unsignedIntValue & mask) >> (8 - sBit - nBits + 1);
          } else {
            int mask = (pow(2, nBits).toInt() - 1);
            unsignedIntValue = (unsignedIntValue >> (noOfBytes * 8 - nBits - sBit + 1)) & mask;
          }
        }

        // Handle Signal Type (Signed vs Unsigned)
        if (pidType == "SIGNED" || item.numType == "SIGNED") {
          int signedValue = _toSigned(unsignedIntValue, noOfBytes);
          dataValue = ((signedValue * resolution) + offset).toString();
        } else if (item.unit == "ASCII") {
           dataValue = String.fromCharCodes(pidBytes).replaceAll("\x00", "").trim();
        } else {
          // Default Continuous
          dataValue = ((unsignedIntValue * resolution) + offset).toString();
        }

        // Enumerated mapping (if frameOfPidMessage exists)
        if (item.frameOfPidMessage != null && item.frameOfPidMessage!.isNotEmpty) {
          for (var msg in item.frameOfPidMessage!) {
            if (int.tryParse(msg.code ?? "") == unsignedIntValue) {
              dataValue = msg.message ?? dataValue;
              break;
            }
          }
        }

        databyteArray.add(ReadParameterResponseIvn(
          pidName: item.pidDescription,
          responseValue: dataValue,
          status: "NO_ERROR",
          unit: item.unit,
        ));
      } else {
        databyteArray.add(ReadParameterResponseIvn(
          pidName: item.pidDescription,
          responseValue: "ERR",
          status: getivnframe.ecuResponseStatus,
          unit: "",
        ));
      }
    }
  } catch (e) {
    print("Parsing Error: $e");
  }
  return databyteArray;
}
/// Helper for 2's complement conversion
int _toSigned(int value, int byteCount) {
  int bits = byteCount * 8;
  int max = pow(2, bits).toInt();
  int limit = pow(2, bits - 1).toInt();
  return (value >= limit) ? value - max : value;
}

Future<List<WriteParameterResponse>?> writeParameters(
  int noOfParameters,
  WriteParameterIndex writeParameterIndex,
  List<WriteParameterPID> writeParameterCollection,
) async {
  try {
    List<WriteParameterResponse> resultList = [];

    for (var pidItem in writeParameterCollection) {
      int diagnosticsMode = 0x00;
      int getSeedIndex = 0x00;
      // Convert enum to string for logic checking
      String indexStr = writeParameterIndex.toString();

      // 1. Session and Security Index Mapping
      if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
        diagnosticsMode = 0x03;
        getSeedIndex = 0x09;
      } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102 ||
          writeParameterIndex == WriteParameterIndex.UDS_SK0102_DS1003) {
        diagnosticsMode = 0x03;
        getSeedIndex = 0x01;
      } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
        diagnosticsMode = 0x03;
        getSeedIndex = 0x0B;
      } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
        diagnosticsMode = 0x03;
        getSeedIndex = 0x03;
      } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
        diagnosticsMode = 0x03;
        getSeedIndex = 0x05;
      } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003) {
        diagnosticsMode = 0x03;
      }

      // Initialize Response (Make sure ResponseArrayStatus class exists)
      var response = ResponseArrayStatus();
      Uint8List txFrame = Uint8List(2);
      
      int indexSK = indexStr.indexOf("SK");
      int indexDS = indexStr.indexOf("DS1");

      // 2. Security Access & Session Control Sequence
      if (indexStr.contains("NA")) {
        response.ecuResponseStatus = "NOERROR";
      } else if (indexSK < 0) {
        txFrame[0] = 0x10;
        txFrame[1] = diagnosticsMode;
        response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
      } else if (indexSK >= 0 && indexSK < indexDS) {
        // Security first
      // Pass the enum object directly, providing a default enum value if null
response = await sendSeedKey(getSeedIndex, pidItem.seedKeyIndex ?? SeedKeyIndexType.values[0]);
        if (response.ecuResponseStatus == "NOERROR") {
          txFrame[0] = 0x10;
          txFrame[1] = diagnosticsMode;
          response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
        }
      } else {
        // Session first
        txFrame[0] = 0x10;
        txFrame[1] = diagnosticsMode;
        response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
        if (response.ecuResponseStatus == "NOERROR") {
         // Pass the enum object directly, providing a default enum value if null
response = await sendSeedKey(getSeedIndex, pidItem.seedKeyIndex ?? SeedKeyIndexType.values[0]);
        }
      }

      // 3. Write Data By Identifier (Service 0x2E)
      if (response.ecuResponseStatus == "NOERROR" || indexStr.contains("NA")) {
        // Ensure writePid is not null
        String pidHex = pidItem.writePid ?? "";
        Uint8List writeParaPID = Uint8List.fromList(hex.decode(pidHex));
        int totalBytes = pidItem.totalBytes ?? 0;
        
        // Frame: [Service 2E] + [PID Bytes] + [Data Bytes]
        Uint8List writeFrame = Uint8List(1 + writeParaPID.length + totalBytes);
        writeFrame[0] = 0x2E;
        writeFrame.setRange(1, 1 + writeParaPID.length, writeParaPID);

        if (pidItem.variantList != null) {
          for (int k = 0; k < pidItem.variantList!.length; k++) {
            var variant = pidItem.variantList![k];

            if (variant.datatype == "IQA" && pidItem.writeInput != null) {
              const String iqaLookup = "ABCDEFGHIKLMNOPRSTUVWXYZ12345678";
              Uint8List iqaY = Uint8List(7);
              Uint8List iqaX = Uint8List(8);

              for (int i = 0; i < 7; i++) {
                int charToMatch = pidItem.writeInput![(7 * k) + i];
                int lookupIndex = iqaLookup.indexOf(String.fromCharCode(charToMatch).toUpperCase());
                iqaY[i] = (lookupIndex != -1) ? lookupIndex : 0;
              }

              int temp = ((iqaY[0] & 0x1F) << 27) |
                         ((iqaY[1] & 0x1F) << 22) |
                         ((iqaY[2] & 0x1F) << 17) |
                         ((iqaY[3] & 0x1F) << 12) |
                         ((iqaY[4] & 0x1F) << 7)  |
                         ((iqaY[5] & 0x1F) << 2);

              iqaX[0] = (temp >> 24) & 0xFF;
              iqaX[1] = (temp >> 16) & 0xFF;
              iqaX[2] = (temp >> 8) & 0xFF;
              iqaX[3] = temp & 0xFF;
              iqaX[4] = (iqaY[6] << 3) & 0xFF;

              int startPos = 1 + writeParaPID.length + (variant.startByte ?? 0);
              writeFrame.setRange(startPos, startPos + 8, iqaX);
            } else if (pidItem.writeInput != null) {
              int startPos = 1 + writeParaPID.length + (variant.startByte ?? 0);
              writeFrame.setRange(startPos, startPos + pidItem.writeInput!.length, pidItem.writeInput!);
            }
          }
        }

        response = await _dongleComm.CAN_TxRx(writeFrame.length, hex.encode(writeFrame));

        resultList.add(WriteParameterResponse(
          status: response.ecuResponseStatus,
          dataArray: response.actualDataBytes,
          pidName: pidItem.pidName,
          pidNumber: pidItem.writeParaNo,
          responseValue: response.ecuResponseStatus,
        ));
      } else {
        resultList.add(WriteParameterResponse(
          status: response.ecuResponseStatus,
          pidName: pidItem.pidName,
          pidNumber: pidItem.writeParaNo,
          responseValue: response.ecuResponseStatus,
        ));
      }
    }
    return resultList;
  } catch (e) {
    print("Error in writeParameters: $e");
    return null;
  }
}


Future<WriteParameterResponse> actuatorTestWriteParameters(
  WriteParameterIndex writeParameterIndex,
  SeedKeyIndexType seedKeyIndex,
  List<Uint8List> actuatorCmd,
) async {
  WriteParameterResponse writeParameterResp = WriteParameterResponse();
  
  try {
    int diagnosticsMode = 0x00;
    int getSeedIndex = 0x00;
    String indexStr = writeParameterIndex.toString();

    // 1. Mapping Session and Seed/Key Indices
    if (writeParameterIndex == WriteParameterIndex.UDS) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x01;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x09;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102 ||
               writeParameterIndex == WriteParameterIndex.UDS_SK0102_DS1003) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x01;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x0B;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x03;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x05;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003) {
      diagnosticsMode = 0x03;
    }

    ResponseArrayStatus response = ResponseArrayStatus();
    Uint8List txFrame = Uint8List(2);
    
    int indexSK = indexStr.indexOf("SK");
    int indexDS = indexStr.indexOf("DS1");

    // 2. Logic for Security Access and Diagnostic Session order
    if (indexStr.contains("NA")) {
      // Logic for NA: usually means no preamble required
      response.ecuResponseStatus = "NOERROR"; 
    } else if (indexSK < 0) {
      // Just Diagnostic Session
      txFrame[0] = 0x10;
      txFrame[1] = diagnosticsMode;
      response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
    } else if (indexSK >= 0 && indexSK < indexDS) {
      // SeedKey First, then Session
     response = await sendSeedKey(getSeedIndex, seedKeyIndex); // Correct: passes the Enum
      if (response.ecuResponseStatus == "NOERROR") {
        txFrame[0] = 0x10;
        txFrame[1] = diagnosticsMode;
        response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
      }
    } else {
      // Session First, then SeedKey
      txFrame[0] = 0x10;
      txFrame[1] = diagnosticsMode;
      response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
      if (response.ecuResponseStatus == "NOERROR") {
       response = await sendSeedKey(getSeedIndex, seedKeyIndex); // Correct: passes the Enum
      }
    }

    // 3. Actuator Command Execution (Service 0x2F / IO Control)
    if (response.ecuResponseStatus == "NOERROR") {
      for (var item in actuatorCmd) {
        // Send actual actuator control bytes
        response = await _dongleComm.CAN_TxRx(item.length, hex.encode(item));
        
        writeParameterResp = WriteParameterResponse(
          status: response.ecuResponseStatus,
          dataArray: response.actualDataBytes,
          responseValue: response.ecuResponseStatus,
        );
      }
    } else {
      // Handle preamble failure
      writeParameterResp = WriteParameterResponse(
        status: response.ecuResponseStatus,
        dataArray: response.actualDataBytes,
        responseValue: response.ecuResponseStatus,
      );
    }
  } catch (e) {
    // Handle or log exception
    print("Error in Actuator Test: $e");
  }

  return writeParameterResp;
}

Future<ResponseArrayStatus> sendSeedKey(
  int getSeedIndex, 
  SeedKeyIndexType seedKeyIndex,
) async {
  ResponseArrayStatus response = ResponseArrayStatus();
  Uint8List txFrame = Uint8List(2);

  // 1. Send 'Get Seed' command (Service 0x27)
  txFrame[0] = 0x27;
  txFrame[1] = getSeedIndex;

  response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
  String? status = response.ecuResponseStatus;

  // 2. Handle 'Required Time Delay Not Expired' (NRC 0x37)
  // We use Future.delayed to keep the UI responsive while waiting
  while (status == "ECUERROR REQUIREDTIMEDELAYNOTEXPIRED") {
    await Future.delayed(const Duration(milliseconds: 300));
    response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
    status = response.ecuResponseStatus;
  }

  // 3. If Seed is received successfully
  if (status == "NOERROR") {
    Uint8List rxArray = response.actualDataBytes ?? Uint8List(0);
    // ignore: unused_local_variable
    int rxSize = rxArray.length;

    // The seed is typically everything after the first 2 bytes (0x67 [SubFunction])
    // Service 0x27 + 0x01 (Request Seed) results in 0x67 + 0x01 + [Seed Bytes]
    Uint8List seedArray = rxArray.sublist(2);

    // Prepare variables for the Seed-Key calculation
    Uint8List actualKey = Uint8List(32);
    int numKeyBytes = 0; // This will be updated by the calculation method
    
    // Calculate the Key based on the received Seed
    // Note: You will need to implement this logic in your ECUCalculateSeedkey class
    var calculationResult = _calculateSeedKey.calculate(
      seedKeyIndex,
      seedArray,
      actualKey,
    );

    // numKeyBytes should be set by your calculation logic (usually 4 or 8 bytes)
    numKeyBytes = calculationResult.keyLength; 

    // 4. Send the 'Send Key' command
    // Sub-function for key is always SeedIndex + 1
    Uint8List keyTxFrame = Uint8List(2 + numKeyBytes);
    keyTxFrame[0] = 0x27;
    keyTxFrame[1] = getSeedIndex + 1;

    // Copy the calculated key into the transmission frame
    keyTxFrame.setRange(2, 2 + numKeyBytes, actualKey);

    // Send the calculated Key to the ECU
    response = await _dongleComm.CAN_TxRx(keyTxFrame.length, hex.encode(keyTxFrame));
  }

  return response;
}


// Global or Class-level variables to track state
bool testCondition = false;
bool stopTimer = true;

Future<ResponseArrayStatus> iorTestParameters1({
  required SeedKeyIndexType seedKeyIndex1,
  required WriteParameterIndex writeParameterIndex,
  required String startCommand,
  required String requestCommand,
  required String stopCommand,
  required bool inputTestCondition,
  required int bitPosition,
  required String activeCommand,
  required String completeCommand,
  required String failCommand,
  required bool isStop,
  required int timeBase,
}) async {
  print("-------START IOR TEST METHOD-------");
  ResponseArrayStatus responseArrayStatus = ResponseArrayStatus();

  if (!isStop) {
    print("-------Entered-------");
    testCondition = true;
    int diagnosticsMode = 0x00;
    int getSeedIndex = 0x00;

    // 1. Session and Seed Index Mapping
    if (writeParameterIndex == WriteParameterIndex.UDS) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x01;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x09;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x01;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x0B;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x03;
    } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
      diagnosticsMode = 0x03;
      getSeedIndex = 0x05;
    }

    // 2. Start Diagnostic Session
    Uint8List txFrame = Uint8List(2);
    txFrame[0] = 0x10;
    txFrame[1] = diagnosticsMode;

    print("-------Send the parameter ID to the ECU-------");
    responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));

    if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
      // 3. Security Access (Request Seed)
      txFrame[0] = 0x27;
      txFrame[1] = getSeedIndex;
      print("-------Send get seed command to ECU-------");
      responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));

      if (responseArrayStatus.ecuResponseStatus == "ECUERROR_REQUIREDTIMEDELAYNOTEXPIRED") {
        await Future.delayed(const Duration(milliseconds: 11000));
        responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
      }

      if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
        // 4. Send Security Key
        responseArrayStatus = await sendSeedKey(getSeedIndex, seedKeyIndex1);

        if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
          print("-------START COMMAND SENDING-------");
          responseArrayStatus = await _dongleComm.CAN_TxRx(startCommand.length ~/ 2, startCommand);

          if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
            // 5. Timer Logic (Async Countdown)
            if (timeBase > 0) {
              stopTimer = true;
              testCondition = true;
              
              int localTimeBase = timeBase;
              Timer.periodic(const Duration(seconds: 1), (timer) async {
                localTimeBase -= 1;
                print("Count : $localTimeBase");

                if (localTimeBase < 1 && testCondition) {
                  print("Condition True : $localTimeBase");
                  stopTimer = testCondition = false;
                  timer.cancel();
                  print("-------STOP COMMAND SENDING-------");
                  await _dongleComm.CAN_TxRx(stopCommand.length ~/ 2, stopCommand);
                }
                
                if (!stopTimer) timer.cancel();
              });
            }

            // 6. Polling Loop (Request Command)
            while (testCondition) {
              responseArrayStatus = await _dongleComm.CAN_TxRx(requestCommand.length ~/ 2, requestCommand);

              if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
                Uint8List rxData = responseArrayStatus.actualDataBytes!;
                int activeByte = rxData[bitPosition - 1];
                
                int activeVal = int.parse(activeCommand, radix: 16);
                int completeVal = int.parse(completeCommand, radix: 16);
                int failVal = int.parse(failCommand, radix: 16);

                if (activeByte != activeVal) {
                  testCondition = false;
                  if (activeByte == completeVal) {
                    responseArrayStatus.ecuResponseStatus = "Test Completed";
                  } else if (activeByte == failVal) {
                    responseArrayStatus.ecuResponseStatus = "Test Aborted";
                  }
                  testCondition = stopTimer = false;
                }
              } else {
                testCondition = stopTimer = false;
              }
              // Add a small delay to the while loop to prevent CPU pinning
              await Future.delayed(const Duration(milliseconds: 100));
            }
          }
        }
      }
    }
  } else {
    // 7. Manual Stop Logic
    stopTimer = testCondition = false;
    print("-------STOP COMMAND SENDING------- Stop");
    responseArrayStatus = await _dongleComm.CAN_TxRx(stopCommand.length ~/ 2, stopCommand);
    if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
      responseArrayStatus.ecuResponseStatus = "Test Stopped";
    }
  }

  return responseArrayStatus;
}


Future<ResponseArrayStatus> iorTestParameters({
  required SeedKeyIndexType seedKeyIndex1,
  required WriteParameterIndex writeParameterIndex,
  required String startCommand,
  required String requestCommand,
  required String stopCommand,
  required bool testConditionParam,
  required int bitPosition,
  required List<String> activeCommand,
  required String completeCommand,
  required String failCommand,
  required bool isStop,
  required int timeBase,
}) async {
  print("-------START IOR TEST METHOD-------");
  ResponseArrayStatus responseArrayStatus = ResponseArrayStatus();
  print("-------Entered-------");

  // In Flutter/Dart, state variables like test_condition are usually 
  // managed in a State class or a Controller.
  testCondition = true; 
  
  int diagnosticsMode = 0x00;
  int getSeedIndex = 0x00;

  // 1. Session and Seed Index Mapping
  if (writeParameterIndex == WriteParameterIndex.UDS) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x01;
  } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK090A) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x09;
  } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0102) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x01;
  } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0B0C) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x0B;
  } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0304) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x03;
  } else if (writeParameterIndex == WriteParameterIndex.UDS_DS1003_SK0506) {
    diagnosticsMode = 0x03;
    getSeedIndex = 0x05;
  }

  // 2. Send Diagnostic Session Command (Service 0x10)
  Uint8List txFrame = Uint8List.fromList([0x10, diagnosticsMode]);
  print("-------Send the parameter ID to the ECU-------");
  responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));

  if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
    // 3. Request Seed (Service 0x27)
    txFrame = Uint8List.fromList([0x27, getSeedIndex]);
    print("-------Send get seed command to ECU-------");
    responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));

    // Handle Time Delay NRC 0x37
    if (responseArrayStatus.ecuResponseStatus == "ECUERROR_REQUIREDTIMEDELAYNOTEXPIRED") {
      // Use await instead of Thread.Sleep to keep UI responsive
      await Future.delayed(const Duration(milliseconds: 11000));
      responseArrayStatus = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
    }

    if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
      // 4. Calculate and Send Security Key
      Uint8List rxData = responseArrayStatus.actualDataBytes!;
      Uint8List seedArray = rxData.sublist(2); // Equivalent to Array.Copy(..., 2, ...)

      Uint8List actualKey = Uint8List(32);
      int numKeyBytes = 0;
      
      // Call your SeedKey calculation logic
      var result = _calculateSeedKey.calculate(
        seedKeyIndex1, 
        seedArray, 
        actualKey
      );
      numKeyBytes = result.keyLength;

      // 5. Send Key to ECU
      Uint8List keyTxFrame = Uint8List(numKeyBytes + 2);
      keyTxFrame[0] = 0x27;
      keyTxFrame[1] = getSeedIndex + 1; // Sub-function for SendKey
      keyTxFrame.setRange(2, 2 + numKeyBytes, actualKey);

      responseArrayStatus = await _dongleComm.CAN_TxRx(keyTxFrame.length, hex.encode(keyTxFrame));

      if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
        // 6. Start the Routine (Service 0x31)
        print("-------START COMMAND SENDING-------");
        responseArrayStatus = await _dongleComm.CAN_TxRx(
          startCommand.length ~/ 2, 
          startCommand
        );
      }
    }
  }

  return responseArrayStatus;
}

bool activeCon = false;

// Future<ResponseArrayStatus> iorTestParameters2({
//    SeedKeyIndexType? seedKeyIndex1,
//    WriteParameterIndex? writeParameterIndex,
//    String? startCommand,
//    String? requestCommand,
//    String? stopCommand,
//    bool? inputTestCondition,
//    int? bitPosition,
//    List<String>? activeCommands,
//    String? completeCommand,
//    String? failCommand,
//    bool? isStop,
//    int? timeBase,
//    bool? isTimebase,
// }) async {
//   print("-------START IOR TEST METHOD-------");
//   ResponseArrayStatus responseArrayStatus = ResponseArrayStatus();

//   if (!isStop) {
//     // 1. Timer Logic (Async Background Task)
//     if (isTimebase && timeBase > 0) {
//       stopTimer = true;
//       testCondition = true;
//       int localTimeCounter = timeBase;

//       Timer.periodic(const Duration(seconds: 1), (timer) async {
//         localTimeCounter -= 1;
//         print("Count : $localTimeCounter");

//         if (localTimeCounter < 1 && testCondition) {
//           print("Condition True : $localTimeCounter");
//           stopTimer = testCondition = false;
//           timer.cancel();
          
//           print("-------STOP COMMAND SENDING-------");
//           // Note: In Flutter, we await the result rather than using .Result
//           var stopResult = await _dongleComm.CAN_TxRx(
//             stopCommand.length ~/ 2, 
//             stopCommand
//           );
          
//           if (stopResult.ecuResponseStatus == "NOERROR") {
//             print("Test Stopped successfully via Timer");
//           }
//         }

//         if (!stopTimer) timer.cancel();
//       });
//     } else {
//       testCondition = true;
//     }

//     // 2. Polling Loop (Request Status)
//     while (testCondition) {
//       responseArrayStatus = await _dongleComm.CAN_TxRx(
//         requestCommand.length ~/ 2, 
//         requestCommand
//       );

//       if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
//         Uint8List rxBytes = responseArrayStatus.actualDataBytes!;
//         int currentStatusByte = rxBytes[bitPosition - 1];
        
//         // Parse the complete command for comparison
//         int completeByteVal = int.parse(completeCommand, radix: 16);
        
//         activeCon = false;
        
//         // Check if current byte matches any of the active commands
//         for (var activeHex in activeCommands) {
//           int activeByteVal = int.parse(activeHex, radix: 16);
//           if (currentStatusByte == activeByteVal) {
//             activeCon = true;
//           }
//           print("Compare Byte = $currentStatusByte - $completeByteVal - $activeByteVal");
//         }

//         // 3. Status Evaluation Logic
//         if (!activeCon) {
//           testCondition = false;
//           stopTimer = false;

//           if (currentStatusByte == completeByteVal) {
//             responseArrayStatus.ecuResponseStatus = "Test Completed";
//           } else if (currentStatusByte == int.parse(failCommand, radix: 16)) {
//             responseArrayStatus.ecuResponseStatus = "Test Aborted";
//           }
//         }
//       } else {
//         // Stop on ECU Error
//         testCondition = stopTimer = false;
//       }

//       // Vital: Prevents the UI thread from locking up during the while loop
//       await Future.delayed(const Duration(milliseconds: 100));
//     }
//   } else {
//     // 4. Immediate Stop Logic
//     stopTimer = testCondition = false;
//     print("-------STOP COMMAND SENDING------- Stop");
    
//     responseArrayStatus = await _dongleComm.CAN_TxRx(
//       stopCommand.length ~/ 2, 
//       stopCommand
//     );
    
//     if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
//       responseArrayStatus.ecuResponseStatus = "Test Stopped";
//     }
//   }

//   return responseArrayStatus;
// }

Future<ResponseArrayStatus> iorTestParameters2({
  SeedKeyIndexType? seedKeyIndex1,
  WriteParameterIndex? writeParameterIndex,
  String? startCommand,
  String? requestCommand,
  String? stopCommand,
  bool? inputTestCondition,
  int? bitPosition,
  List<String>? activeCommands,
  String? completeCommand,
  String? failCommand,
  bool? isStop,
  int? timeBase,
  bool? isTimebase,
}) async {
  print("-------START IOR TEST METHOD-------");

  ResponseArrayStatus responseArrayStatus = ResponseArrayStatus();

  bool stop = isStop ?? false;
  bool timebaseEnabled = isTimebase ?? false;
  int tb = timeBase ?? 0;

  if (!stop) {

    // TIMER LOGIC
    if (timebaseEnabled && tb > 0) {
      stopTimer = true;
      testCondition = true;
      int localTimeCounter = tb;

      Timer.periodic(const Duration(seconds: 1), (timer) async {
        localTimeCounter--;

        print("Count : $localTimeCounter");

        if (localTimeCounter < 1 && testCondition) {
          stopTimer = false;
          testCondition = false;
          timer.cancel();

          print("-------STOP COMMAND SENDING-------");

          var stopResult = await _dongleComm.CAN_TxRx(
            (stopCommand!.length ~/ 2),
            stopCommand,
          );

          if (stopResult.ecuResponseStatus == "NOERROR") {
            print("Test stopped via Timer");
          }
        }

        if (!stopTimer) timer.cancel();
      });
    } else {
      testCondition = true;
    }

    // POLLING LOOP
    while (testCondition) {
      responseArrayStatus = await _dongleComm.CAN_TxRx(
        (requestCommand!.length ~/ 2),
        requestCommand,
      );

      if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
        Uint8List rxBytes = responseArrayStatus.actualDataBytes!;
        int currentStatusByte = rxBytes[(bitPosition ?? 1) - 1];

        int completeByteVal = int.parse(completeCommand!, radix: 16);

        activeCon = false;

        for (var activeHex in (activeCommands ?? [])) {
          int activeByteVal = int.parse(activeHex, radix: 16);

          if (currentStatusByte == activeByteVal) {
            activeCon = true;
          }

          print("Compare Byte = $currentStatusByte - $completeByteVal - $activeByteVal");
        }

        if (!activeCon) {
          testCondition = false;
          stopTimer = false;

          if (currentStatusByte == completeByteVal) {
            responseArrayStatus.ecuResponseStatus = "Test Completed";
          } else if (currentStatusByte ==
              int.parse(failCommand!, radix: 16)) {
            responseArrayStatus.ecuResponseStatus = "Test Aborted";
          }
        }
      } else {
        testCondition = false;
        stopTimer = false;
      }

      await Future.delayed(const Duration(milliseconds: 100));
    }
  } else {
    stopTimer = false;
    testCondition = false;

    print("-------STOP COMMAND SENDING------- Stop");

    responseArrayStatus = await _dongleComm.CAN_TxRx(
      (stopCommand!.length ~/ 2),
      stopCommand,
    );

    if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
      responseArrayStatus.ecuResponseStatus = "Test Stopped";
    }
  }

  return responseArrayStatus;
}

Future<ResponseArrayStatus> startIdIOR(
  SeedKeyIndexType seedKeyIndex1,
  WriteParameterIndex writeParameterIndex,
  String startCommand,
) async {
  print("-------START IOR TEST METHOD-------");
  print("-------Entered-------");

  // In Flutter, these state flags are usually part of a controller or provider
  testCondition = true; 

  int diagnosticsMode = 0x00;
  int getSeedIndex = 0x00;

  // 1. Session and Seed Index Mapping
  switch (writeParameterIndex) {
    case WriteParameterIndex.UDS:
    case WriteParameterIndex.UDS_DS1003_SK0102:
    case WriteParameterIndex.UDS_SK0102_DS1003:
      diagnosticsMode = 0x03;
      getSeedIndex = 0x01;
      break;
    case WriteParameterIndex.UDS_DS1003_SK090A:
      diagnosticsMode = 0x03;
      getSeedIndex = 0x09;
      break;
    case WriteParameterIndex.UDS_DS1003_SK0B0C:
      diagnosticsMode = 0x03;
      getSeedIndex = 0x0B;
      break;
    case WriteParameterIndex.UDS_DS1003_SK0304:
      diagnosticsMode = 0x03;
      getSeedIndex = 0x03;
      break;
    case WriteParameterIndex.UDS_DS1003_SK0506:
      diagnosticsMode = 0x03;
      getSeedIndex = 0x05;
      break;
    case WriteParameterIndex.UDS_DS1003:
      diagnosticsMode = 0x03;
      break;
    // ignore: unreachable_switch_default
    default:
      break;
  }

  ResponseArrayStatus response = ResponseArrayStatus();
  Uint8List txFrame = Uint8List(2);
  
  String enumString = writeParameterIndex.name;
  int indexSK = enumString.indexOf("SK");
  int indexDS = enumString.indexOf("DS1");

  // 2. Logic Flow for Session Control and Security Access
  if (enumString == "NA") {
    // Do nothing
  } else if (indexSK < 0) {
    // Session only
    txFrame[0] = 0x10;
    txFrame[1] = diagnosticsMode;
    response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
  } else if (indexSK >= 0 && indexSK < indexDS) {
    // Security first, then Session
    response = await sendSeedKey(getSeedIndex, seedKeyIndex1);
    if (response.ecuResponseStatus == "NOERROR") {
      txFrame[0] = 0x10;
      txFrame[1] = diagnosticsMode;
      response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
    }
  } else {
    // Session first, then Security
    txFrame[0] = 0x10;
    txFrame[1] = diagnosticsMode;
    response = await _dongleComm.CAN_TxRx(2, hex.encode(txFrame));
    if (response.ecuResponseStatus == "NOERROR") {
      response = await sendSeedKey(getSeedIndex, seedKeyIndex1);
    }
  }

  // 3. Final Command Sending (Routine Control 0x31)
  if (response.ecuResponseStatus == "NOERROR") {
    print("-------START COMMAND SENDING-------");
    // length / 2 assumes startCommand is a Hex String
    response = await _dongleComm.CAN_TxRx(startCommand.length ~/ 2, startCommand);
  }

  return response;
}


/// Requests the current status of the IOR test
Future<ResponseArrayStatus> requestIdIOR(String requestCommand) async {
  print("-------START IOR TEST METHOD-------");
  
  // Assuming dongleComm.CAN_TxRx takes (int length, String payload)
  // ~/ is integer division in Dart
  ResponseArrayStatus responseArrayStatus = await _dongleComm.CAN_TxRx(
    requestCommand.length ~/ 2, 
    requestCommand
  );

  return responseArrayStatus;
}

/// Stops the IOR test and resets control flags on failure
Future<ResponseArrayStatus> stopIdIOR(String stopCommand) async {
  print("-------STOP IOR TEST METHOD-------");
  print("STOP COMMAND SENDING : $stopCommand");

  ResponseArrayStatus responseArrayStatus = await _dongleComm.CAN_TxRx(
    stopCommand.length ~/ 2, 
    stopCommand
  );

  if (responseArrayStatus.ecuResponseStatus == "NOERROR") {
    // Success logic can be placed here if needed
  } else {
    // Resetting global/class-level flags used for polling
    testCondition = false;
    stopTimer = false;
  }
  
  return responseArrayStatus;
}

Future<String?> startEcuUnlocking(
  String txFrame, 
  String txFrequency, 
  String txTotalTime
) async {
  try {
    // 1. Prepare parameters
    int frameLen = txFrame.length ~/ 2;
    int frequencyMs = int.tryParse(txFrequency) ?? 100;
    int totalTimeMs = int.tryParse(txTotalTime) ?? 5000;
    
    // Stopwatch to track total duration
    Stopwatch stopwatch = Stopwatch()..start();
    
    // Completer allows us to return the function only after the timer finishes
    Completer<String> completer = Completer<String>();

    // 2. Start the Periodic Timer
    Timer.periodic(Duration(milliseconds: frequencyMs), (timer) async {
      if (stopwatch.elapsedMilliseconds < totalTimeMs) {
        // Send the frame asynchronously
        try {
          // Assuming _dongleComm.CAN_TxRx is your communication method
          var response = await _dongleComm.CAN_TxRx(frameLen, txFrame);
          debugPrint("Sent frame: $txFrame, Response: ${response.ecuResponseStatus}");
        } catch (e) {
          debugPrint("Transmission Error: $e");
        }
      } else {
        // 3. Cleanup and finish
        stopwatch.stop();
        timer.cancel();
        completer.complete("FINISHED"); // Or any status mapping you prefer
      }
    });

    return await completer.future;
  } catch (ex) {
    debugPrint("EcuUnlocking Exception: $ex");
    return null;
  }
}

// Use 'int' in Dart as it handles 64-bit integers (replaces uint/long)
int totalBytesToBeFlashed = 0;
int realTimeBytesFlashed = 0;

/// Calculates the current progress as a decimal (0.0 to 1.0)
Future<double> getRuntimeFlashPercent() async {
  if (totalBytesToBeFlashed == 0) return 0.0;
  
  // In Dart, int / double automatically returns a double
  double runtimeFlashPercent = realTimeBytesFlashed / totalBytesToBeFlashed;
  return runtimeFlashPercent;
}

/// Resets the flashing counters
Future<void> resetPercentage() async {
  totalBytesToBeFlashed = 0;
  realTimeBytesFlashed = 0;
}

// Equivalent to List<LoopModel> loopModelList = new List<LoopModel>();
List<LoopModel> loopModelList = [];

Future<dynamic> flashInterpreter(
  FlashConfig flashConfigData,
  int noOfSectors,
  List<FlashingMatrix> sectorData,
  String interpreterFile,
) async {
  // ignore: unused_local_variable
  double runtimeFlashPercent = 0;
  // ignore: unused_local_variable
  int realTimeBytesFlashed = 0;
  // ignore: unused_local_variable
  int totalBytesToBeFlashed = 0;

  ResponseArrayStatus? reprogrammingResponse = ResponseArrayStatus();
  List<LoopModel> loopModelList = [];

  try {
    List<String> lineData = interpreterFile.split('\n');

    for (int i = 0; i < noOfSectors; i++) {
      // Added ?? '' and default radix check to handle potential nulls in sectorData
      int start = int.parse(sectorData[i].jsonStartAddress ?? '0', radix: 16);
      int end = int.parse(sectorData[i].jsonEndAddress ?? '0', radix: 16);
      totalBytesToBeFlashed += (end - start + 1);
    }

    Uint8List seedKey = Uint8List(0);
    int currSectorIndex = 0;
    bool isLoopPresent = false;
    int loopInit = 0;
    bool skipKey = false;

    for (int i = 0; i < lineData.length; i++) {
      String formattedLine = lineData[i].replaceAll('\r', '').trim();

      if (formattedLine.startsWith("//") || formattedLine.isEmpty) continue;
      if (skipKey) {
        skipKey = false;
        continue;
      }

      List<String> parts = formattedLine.split(':');
      String command = parts[0];
      String info = parts.length > 1 ? parts[1] : "";

      if (["send", "sendroutine", "sendroutinekwp", "sendignore"].contains(command)) {
        var splitData = info.split('+');
        BytesBuilder txFrameBuilder = BytesBuilder();

        for (var item in splitData) {
          if (!item.contains("<")) {
            txFrameBuilder.add(hex.decode(item.trim()));
          } else {
            int endIndex = item.indexOf('>');
            String bracketString = item.substring(1, endIndex);
            var bktParts = bracketString.split(',');
            String reference = bktParts[0];
            
            bool isCopyMSB = bktParts[1].contains('-');
            int copyLength = int.parse(isCopyMSB ? bktParts[1].substring(1) : bktParts[1], radix: 16);

            Uint8List copyArray = Uint8List(0);

            if (reference.contains("key")) {
              copyArray = seedKey;
            } else if (reference.contains("addr") || reference.contains("len") || reference.contains("checksum")) {
              int index;
              if (reference.contains("[i]")) {
                index = loopModelList.last.i ?? 0; // Fix: provide default for int?
              } else {
                index = int.tryParse(RegExp(r'\d+').firstMatch(reference)?.group(0) ?? "0") ?? 0;
                currSectorIndex = index;
              }

              if (reference.contains("strt_addr")) {
                // Fix: added null checks for address strings
                String addr = (reference.contains("json") 
                    ? sectorData[index].jsonStartAddress 
                    : sectorData[index].ecuMemMapStartAddress) ?? '0';
                copyArray = Uint8List.fromList(hex.decode(addr.padLeft(copyLength * 2, '0')));
              } else if (reference.contains("len")) {
                int start = int.parse(sectorData[index].jsonStartAddress ?? '0', radix: 16);
                int end = int.parse(sectorData[index].jsonEndAddress ?? '0', radix: 16);
                int len = end - start + 1;
                copyArray = Uint8List.fromList(hex.decode(len.toRadixString(16).padLeft(copyLength * 2, '0')));
              } else if (reference.contains("checksum")) {
                String csum = sectorData[index].jsonCheckSum ?? '0';
                copyArray = Uint8List.fromList(hex.decode(csum.padLeft(copyLength * 2, '0')));
              }
            } else if (reference == "i") {
              copyArray = Uint8List.fromList([(loopModelList.last.i ?? 0) + loopInit]);
            }

            if (!isCopyMSB && copyArray.length > copyLength) {
              copyArray = copyArray.sublist(copyArray.length - copyLength);
            }
            Uint8List finalItem = Uint8List(copyLength);
            for(int k=0; k < copyArray.length && k < copyLength; k++) finalItem[k] = copyArray[k];
            txFrameBuilder.add(finalItem);
          }
        }

        Uint8List txFrame = txFrameBuilder.toBytes();
        reprogrammingResponse = await _dongleComm.canTxRx(txFrame.length, hex.encode(txFrame));

        while (reprogrammingResponse?.ecuResponseStatus == "ECUERROR_REQUIREDTIMEDELAYNOTEXPIRED") {
          await Future.delayed(const Duration(milliseconds: 300));
          reprogrammingResponse = await _dongleComm.canTxRx(txFrame.length, hex.encode(txFrame));
        }

        if (reprogrammingResponse?.ecuResponseStatus != "NOERROR" && command != "sendignore") {
          return reprogrammingResponse?.ecuResponseStatus ?? "ERROR";
        }

        if (command == "sendroutine") {
          String routineReq = "3103${info.split('+')[0].trim().substring(4)}";
          bool isRoutineLoop = true;
          while (isRoutineLoop) {
            await Future.delayed(const Duration(milliseconds: 500));
            reprogrammingResponse = await _dongleComm.canTxRx(routineReq.length ~/ 2, routineReq);
            
            // Fix: Added ! because we know reprogrammingResponse isn't null here based on logic
            if (reprogrammingResponse?.ecuResponseStatus != "NOERROR") return reprogrammingResponse!.ecuResponseStatus!;
            
            int statusByte = reprogrammingResponse!.actualDataBytes![4]; // Fix: added null check for data
            if ([0x01, 0x02, 0x04].contains(statusByte)) isRoutineLoop = false;
          }
        }
      }

      else if (command == "repeatstart") {
        isLoopPresent = true;
        var split = info.split(',');
        int max = split[3] == "noofsectors" ? noOfSectors : int.parse(split[3]);
        loopInit = int.parse(split[2]);

        loopModelList.add(LoopModel()
          ..i = 0
          ..loopId = int.parse(split[0])
          ..maxIndex = max
          ..loopLocation = i);
      } else if (command == "repeatend") {
        loopModelList.last.i = (loopModelList.last.i ?? 0) + 1; // Fix: safely increment int?
        if (loopModelList.last.i! >= (loopModelList.last.maxIndex ?? 0)) {
          loopModelList.removeLast();
          if (loopModelList.isEmpty) isLoopPresent = false;
        } else {
          i = loopModelList.last.loopLocation ?? i;
        }
      }

      else if (command == "sendbulkdata") {
        var splitInfo = info.split(',');
        int blkSeqCnt = int.parse(splitInfo[1]);
        int transferLen = int.parse(splitInfo.last.split('[')[1].split(',')[1].split(']')[0].trim(), radix: 16);

        int index = (isLoopPresent ? loopModelList.last.i : currSectorIndex) ?? 0;
        Uint8List sectorDataBytes = Uint8List.fromList(hex.decode(sectorData[index].jsonData ?? ''));
        int totalSectorSize = sectorDataBytes.length;

        for (int j = 0; j < totalSectorSize; ) {
          int chunkSize = (totalSectorSize - j) < transferLen ? (totalSectorSize - j) : transferLen;
          BytesBuilder bulkBuilder = BytesBuilder();

          for (var part in splitInfo.last.split('+')) {
            if (part.contains("36")) bulkBuilder.add([0x36]);
            else if (part.contains("bsc")) {
              bulkBuilder.add([blkSeqCnt & 0xFF]);
            } else if (part.contains("json_sectordata")) {
              bulkBuilder.add(sectorDataBytes.sublist(j, j + chunkSize));
            }
          }

          Uint8List frame = bulkBuilder.toBytes();
          var resp = await _dongleComm.canTxRx(frame.length, hex.encode(frame));
          if (resp?.ecuResponseStatus != "NOERROR") return resp?.ecuResponseStatus ?? "ERROR";

          j += chunkSize;
          blkSeqCnt++;
          realTimeBytesFlashed += chunkSize;
        }
      }
      
      else if (command == "protocol") {
        await _dongleComm.dongleSetProtocol(int.parse(info));
      } else if (command == "sleep") {
        await Future.delayed(Duration(milliseconds: int.parse(info)));
      }
    }
  } catch (e) {
    return "exception";
  }
  return reprogrammingResponse?.ecuResponseStatus ?? "FINISHED";
}

Future<ResponseArrayStatus?> setDataData(String command) async {
  // Dart uses ~/ for integer division (equivalent to C# length / 2)
  int frameLength = command.length ~/ 2;

  // Await the response from the dongle communication
  var pidResponse = await _dongleComm.CAN_TxRx(frameLength, command);

  return pidResponse;
}


Future<List<ReadParameterResponse>> setRoutineValue(
  int noOfParameters,
  List<ReadParameterPID> readParameterCollection,
  Uint8List actualResponse,
) async {
  List<ReadParameterResponse> databyteArray = [];
  // ignore: unused_local_variable
  int index = 0;

  for (int i = 0; i < readParameterCollection.length; i++) {
    var pidItem = readParameterCollection[i];
    int frameLength = 0; // Matching your C# logic
    String dataValue = "";

   // dev.log("--- START LOOP PID NAME: ${pidItem.pid} ---");

    // Mocking the response as per your C# code
    var pidResponse = ResponseArrayStatus(
      ecuResponseStatus: "NOERROR",
      actualDataBytes: actualResponse,
    );

    try {
      if (pidResponse.ecuResponseStatus == "NOERROR") {
        var rxArray = pidResponse.actualDataBytes;
        double floatPidValue = 0;
        Uint8List outputLiveParaArray = Uint8List(0);

        List<ReadParameterVariableResponse> variableResponses = [];

        for (int k = 0; k < pidItem.variables!.length; k++) {
          var currentVar = pidItem.variables![k];
         // dev.log("--- START LOOP VARIABLE NAME: ${currentVar.pidName} ---");

          if (currentVar.datatype == "CONTINUOUS") {
            int unsignedPidIntValue = 0;
            
            for (int j = 0; j < (currentVar.noOfBytes ?? 0); j++) {
              index++;
              // Calculate index: StartByte + offset(5) + frameLen - 1 + j
              int byteIdx = (currentVar.startByte ?? 0) + 5 + frameLength - 1 + j;
              
              if (byteIdx < rxArray!.length) {
                int shift = ((currentVar.noOfBytes ?? 1) - 1 - j) * 8;
                unsignedPidIntValue |= (rxArray[byteIdx] << shift);
              }
            }

            // Bit-coded logic
            if (currentVar.isBitcoded == true) {
              int noOfBytes = currentVar.noOfBytes ?? 1;
              int noOfBits = currentVar.noofBits ?? 1;
              int startBit = currentVar.startBit ?? 1;

              int mask = (pow(2, noOfBits).toInt()) - 1;
              int shiftAmount = (noOfBytes * 8) - noOfBits - startBit + 1;
              unsignedPidIntValue = (unsignedPidIntValue >> shiftAmount) & mask;
            }

            // Scaling / Resolution
            if (currentVar.readParameterIndex == "UDS_2S_COMPLIMENT" && currentVar.offset == 1) {
              floatPidValue = unsignedPidIntValue * (currentVar.resolution ?? 1.0);
            } else {
              floatPidValue = (unsignedPidIntValue * (currentVar.resolution ?? 1.0)) + (currentVar.offset ?? 0);
            }

            dataValue = floatPidValue.toStringAsFixed(3);
          } 
          
          else if (currentVar.datatype == "ASCII") {
            int start = (currentVar.startByte ?? 0) + 5 + frameLength - 1;
            int len = currentVar.noOfBytes ?? 0;
            
            if (start + len <= rxArray!.length) {
              var subList = rxArray.sublist(start, start + len);
              dataValue = String.fromCharCodes(subList).replaceAll('\u0000', '');
            }
          } 
          
          else if (currentVar.datatype == "BCD" || currentVar.datatype == "HEX") {
            int start = (currentVar.startByte ?? 0) + 5 + frameLength - 1;
            int len = currentVar.noOfBytes ?? 0;
            
            if (start + len <= rxArray!.length) {
              var subList = rxArray.sublist(start, start + len);
              // Convert bytes to Hex string
              dataValue = subList.map((b) => b.toRadixString(16).padLeft(2, '0')).join('').toUpperCase();
            }
          }

          variableResponses.add(ReadParameterVariableResponse(
            pidName: currentVar.pidName,
            pidNumber: currentVar.pidNumber,
            responseValue: dataValue,
          ));
        }

        databyteArray.add(ReadParameterResponse(
          pidId: pidItem.pidId,
          status: pidResponse.ecuResponseStatus,
          dataArray: outputLiveParaArray,
          variables: variableResponses,
        ));
      }
    } catch (e) {
      //dev.log("Error in SetRoutineValue: $e");
      databyteArray.add(ReadParameterResponse(
        status: e.toString(),
        pidId: pidItem.pidId,
      ));
    }
  }
  return databyteArray;
}

}

