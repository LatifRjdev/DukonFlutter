import '../constants/api_endpoints.dart';

/// Where a photo can be loaded from. The server gives the address of a photo
/// it keeps relative to itself, and older products may have a whole link.
String photoUrl(String address) =>
    address.startsWith('/') ? '${ApiEndpoints.baseUrl}$address' : address;
