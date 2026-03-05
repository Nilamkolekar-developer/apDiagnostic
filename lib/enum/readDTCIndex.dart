enum ReadDtcIndex {
UDS_3BYTE_DTC,
UDS_2BYTE12_DTC,
UDS_2BYTE13_DTC,
KWP_2BYTE_DTC,
GENERIC_OBD,
UDS,
KWP_PRIMITIVE
}

enum ClearDtcIndex {
  uds4Bytes,
  uds3Bytes,
  genericObd,
  kwp,
  kwpPrimitive,
}