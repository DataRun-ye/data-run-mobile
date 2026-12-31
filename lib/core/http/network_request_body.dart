sealed class NetworkRequestBody {}

class Empty extends NetworkRequestBody {}

class Json extends NetworkRequestBody {
  Json(this.data);

  final Map<String, dynamic> data;
}

class Text extends NetworkRequestBody {
  Text(this.data);

  final String data;
}
