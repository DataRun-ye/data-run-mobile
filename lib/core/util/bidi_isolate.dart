/// [text] isolated (FSI … PDI, U+2068 … U+2069): inside a line built of
/// labels and values ("{key}: {value}", items joined by « · »), it reads in
/// its own direction, whatever the line's, so that a Latin label in Arabic
/// or an Arabic value in English keeps its place. A file's heading or row
/// cell stands alone and is written without isolates (RecordExport).
String isolated(String text) => '\u2068$text\u2069';
