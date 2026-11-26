import 'package:http/http.dart' as http;
import 'dart:convert';

class NetworkHelper {
  NetworkHelper({required this.url});
  final String url;

  Future<dynamic> getData() async {
    http.Response response = await http
        .get(Uri.parse(url))
        .timeout(const Duration(seconds: 15));
    if (response.statusCode == 200) {
      var data = response.body;
      return jsonDecode(data);
    } else {
      throw Exception("Failed to Load Data \n ${response.statusCode}");
    }
  }
}
