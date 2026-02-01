# Dartdap Package - Complete API Guide

This guide covers the correct API for using the **dartdap** package (v0.11.3) for LDAP operations in Dart.

## 1. Creating an LDAP Connection

Create an `LdapConnection` object with the LDAP server details:

```dart
import 'package:dartdap/dartdap.dart';

// Basic connection
var connection = LdapConnection(
  host: 'ldap.example.com',
  port: 389,          // Standard LDAP port (389) or LDAPS (636)
  ssl: false,         // true for LDAPS (LDAP over SSL/TLS)
  bindDN: DN('uid=admin,dc=example,dc=com'),
  password: 'your_password'
);
```

### Connection Properties:
- **hostname**: LDAP server hostname (default: "localhost")
- **port**: Port number (default: 389 for LDAP, 636 for LDAPS)
- **ssl**: Boolean - false for plain LDAP, true for LDAPS (default: false)
- **bindDN**: Distinguished Name for authentication (use DN class) - null for unauthenticated
- **password**: Password for binding

## 2. Binding with Credentials

After creating the connection, you must explicitly open and bind:

```dart
var connection = LdapConnection(
  host: 'ldap.example.com',
  port: 389,
  bindDN: DN('uid=admin,dc=example,dc=com'),
  password: 'password'
);

try {
  // Open the connection
  await connection.open();
  print('Connection opened');
  
  // Perform the bind (authentication)
  await connection.bind();
  print('Bind successful');
  
  // Now you can perform LDAP operations
  
} catch (e) {
  print('Error: $e');
} finally {
  // Always close the connection
  await connection.close();
}
```

## 3. Searching for Entries

### Using Filter Objects (Preferred Method)

```dart
import 'package:dartdap/dartdap.dart';

Future<void> searchExample() async {
  var connection = LdapConnection(
    host: 'ldap.example.com',
    port: 389,
    bindDN: DN('uid=admin,dc=example,dc=com'),
    password: 'password'
  );

  try {
    await connection.open();
    await connection.bind();
    
    // Define search base
    var baseDN = DN('ou=users,dc=example,dc=com');
    
    // Create a filter
    var filter = Filter.equals('uid', 'john.doe');
    
    // Define attributes to retrieve
    var attributes = ['uid', 'cn', 'mail', 'displayName'];
    
    // Perform the search
    var searchResult = await connection.search(
      baseDN,           // Search base DN
      filter,           // Filter to match entries
      attributes,       // Attributes to return
      sizeLimit: 100    // Maximum number of results
    );
    
    // Process results using stream
    await for (var entry in searchResult.stream) {
      print('DN: ${entry.dn}');
      
      // Access attributes
      if (entry.attributes.containsKey('uid')) {
        var uidAttr = entry.attributes['uid']!;
        print('  UID: ${uidAttr.values}');
      }
    }
    
  } catch (e) {
    print('Search error: $e');
  } finally {
    await connection.close();
  }
}
```

### Filter Examples

The `Filter` class provides static methods for common filter types:

```dart
// Equality filter
var filter = Filter.equals('cn', 'John Doe');

// Presence filter (attribute exists)
var filter = Filter.present('mail');

// Approximate filter
var filter = Filter.approx('cn', 'John Doe');

// Greater than or equals
var filter = Filter.greaterOrEquals('cn', 'John');

// Less than or equals
var filter = Filter.lessOrEquals('cn', 'Zzzz');

// Substring filter
var filter = Filter.substring('cn', 'John');

// AND filter (all conditions must match)
var filter = Filter.and([
  Filter.equals('cn', 'John Doe'),
  Filter.equals('sn', 'Doe')
]);

// OR filter (any condition matches)
var filter = Filter.or([
  Filter.equals('cn', 'John Doe'),
  Filter.equals('cn', 'Jane Doe')
]);

// NOT filter (inverts the filter)
var filter = Filter.not(Filter.equals('cn', 'John'));
```

### Using Query with String Filters (RFC 2254)

```dart
// Alternative to Filter objects
var searchResult = await connection.query(
  baseDN,
  '(&(uid=john.doe)(objectClass=person))',  // RFC 2254 format
  attributes
);
```

**Note**: Using `Filter` objects is preferred as they properly handle special characters and escaping.

## 4. Getting Attributes from Results

### Accessing Attributes from SearchEntry

```dart
await for (var entry in searchResult.stream) {
  print('Distinguished Name: ${entry.dn}');
  
  // Get all attributes
  for (var attr in entry.attributes.values) {
    print('Attribute: ${attr.name}');
    
    // attr.values is a Set of ASN1Objects
    for (var value in attr.values) {
      // Convert to string
      print('  Value: $value');
    }
  }
  
  // Get specific attribute
  var uid = entry.attributes['uid'];
  if (uid != null) {
    for (var value in uid.values) {
      print('UID: $value');
    }
  }
}
```

### Attribute Structure

- **SearchEntry**: Contains `dn` (String) and `attributes` (Map)
- **Attribute**: Has `name` (String) and `values` (Set of ASN1Objects)
- **values**: A Set because LDAP allows attributes to have multiple values

### Working with ASN1Objects

Attribute values are ASN1Objects, typically ASN1OctetStrings:

```dart
// Get attribute as string (simple conversion)
var value = entry.attributes['cn']?.values.first;
if (value != null) {
  var stringValue = '$value';  // Converts to string
  print('CN: $stringValue');
}

// Keep as ASN1Object for operations (server already escaped them)
var memberAttr = entry.attributes['member'];
if (memberAttr != null) {
  for (var value in memberAttr.values) {
    // Use ASN1OctetString directly when sending to server
    var memberDN = DN.fromOctetString(value as ASN1OctetString);
    print('Member: $memberDN');
  }
}
```

## 5. Complete Example

```dart
import 'package:dartdap/dartdap.dart';
import 'package:logging/logging.dart';

Future<void> main() async {
  // Enable logging (optional)
  Logger.root.onRecord.listen((LogRecord r) {
    print('${r.time}: ${r.loggerName}: ${r.level.name}: ${r.message}');
  });
  Logger.root.level = Level.FINE;

  var connection = LdapConnection(
    host: 'ldap.example.com',
    port: 389,
    ssl: false,
    bindDN: DN('uid=admin,dc=example,dc=com'),
    password: 'admin_password'
  );

  try {
    // 1. Open connection
    await connection.open();
    print('✓ Connection opened');
    
    // 2. Bind with credentials
    await connection.bind();
    print('✓ Authentication successful');
    
    // 3. Search for entries
    var baseDN = DN('dc=example,dc=com');
    var filter = Filter.and([
      Filter.equals('objectClass', 'person'),
      Filter.present('mail')
    ]);
    var attrs = ['uid', 'cn', 'mail', 'telephoneNumber'];
    
    var searchResult = await connection.search(baseDN, filter, attrs);
    
    // 4. Get attributes from results
    int count = 0;
    await for (var entry in searchResult.stream) {
      count++;
      print('\n--- Entry $count ---');
      print('DN: ${entry.dn}');
      
      for (var attrName in ['uid', 'cn', 'mail', 'telephoneNumber']) {
        var attr = entry.attributes[attrName];
        if (attr != null && attr.values.isNotEmpty) {
          var values = attr.values.map((v) => '$v').join(', ');
          print('$attrName: $values');
        }
      }
    }
    
  } on LdapResultInvalidCredentialsException {
    print('✗ Authentication failed - invalid credentials');
  } on LdapSocketException catch (e) {
    print('✗ Connection error: $e');
  } on LdapException catch (e) {
    print('✗ LDAP error: $e');
  } finally {
    await connection.close();
    print('\n✓ Connection closed');
  }
}
```

## 6. Important Notes

### DN (Distinguished Name) Class

Always use the `DN` class for distinguished names (not strings):

```dart
// Correct
var baseDN = DN('ou=users,dc=example,dc=com');
var bindDN = DN('uid=admin,dc=example,dc=com');

// Handles special characters properly
var rdn = RDN('ou', 'Engineering');
var dn = rdn + DN('dc=example,dc=com');
```

### Exception Handling

Use specific LDAP exceptions:

```dart
try {
  await connection.bind();
} on LdapResultInvalidCredentialsException {
  // Handle authentication failure
} on LdapResultNoSuchObjectException {
  // Handle DN not found
} on LdapException catch (e) {
  // Handle other LDAP errors
}
```

### Connection Pool (Experimental)

For production applications, consider using `LdapConnectionPool`:

```dart
var pool = LdapConnectionPool(
  host: 'ldap.example.com',
  port: 389,
  bindDN: DN('uid=admin,dc=example,dc=com'),
  password: 'password',
  maxConnections: 5
);

// Pool handles connection management, retry logic, and binding
```

## 7. Key Version Information

- **Latest Version**: 0.11.3
- **Null Safe**: Yes (since 0.5.0)
- **Breaking Changes**: Version 0.9.0+ requires using `DN` class instead of strings

## 8. References

- **Package**: https://pub.dev/packages/dartdap
- **GitHub**: https://github.com/wstrange/dartdap
- **LDAP RFC**: https://tools.ietf.org/html/rfc4511
