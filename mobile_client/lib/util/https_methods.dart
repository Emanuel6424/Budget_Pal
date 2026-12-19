import 'dart:convert';

import 'package:budget_pal/models/budget_status.dart';
import 'package:budget_pal/models/income_settings.dart';
import 'package:budget_pal/models/income_source.dart';
import 'package:budget_pal/models/transaction.dart';
import 'package:budget_pal/models/user.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'endpoints.dart';

/// Thrown by income source calls so callers can react to the status code.
class HttpStatusException implements Exception {
  final int statusCode;
  final String message;
  HttpStatusException(this.statusCode, this.message);

  @override
  String toString() => '$message: $statusCode';
}

class HttpsMethods {
  final headers = {'Content-Type': 'application/json'};

  Future<User?> signUpUser(
    String firstName,
    String lastName,
    String email,
    String password,
  ) async {
    var url = Uri.parse(Endpoints.createUserUrl());

    final body = jsonEncode({
      'firstName': firstName,
      'lastName': lastName,
      'email': email,
      'password': password,
    });

    try {
      final response = await http.post(url, headers: headers, body: body);

      if (response.statusCode == 201) {
        print("User created successfully!");
        var userJson = jsonDecode(response.body);
        return User.fromJson(userJson);
        // TODO: Parse response and store in Provider
      } else {
        print('Failed to create user: ${response.body}');
        return null; // Failure
      }
    } catch (e) {
      print("Error: $e");
      return null; // Failure
    }
  }

  Future<User?> loginUser(String email, String password) async {
    var url = Uri.parse(Endpoints.loginUserUrl());

    final body = jsonEncode({'email': email, 'password': password});

    try {
      final response = await http.post(url, headers: headers, body: body);

      if (response.statusCode == 200) {
        print("Login successful!"); // Fixed message
        var userJson = jsonDecode(response.body);
        return User.fromJson(userJson);

        // TODO: Parse response, create Person object, store in Provider, navigate
      } else if (response.statusCode == 401) {
        throw Exception("User not found or invalid credentials");
        // TODO: Show error to user
      } else {
        throw Exception('Failed to login: ${response.body}');
      }
    } catch (e) {
      print("Error: $e");
      return null;
    }
  }

  Future<User?> getUserByEmail(String email) async {
    var url = Uri.parse(Endpoints.getUserByEmailUrl(email));

    try {
      final response = await http.get(url, headers: headers);

      if (response.statusCode == 200) {
        var userJson = jsonDecode(response.body);
        return User.fromJson(userJson);
      } else {
        print('Failed to fetch user: ${response.body}');
        return null;
      }
    } catch (e) {
      print("Error: $e");
      return null;
    }
  }

  Future<void> createAccount(
    String name,
    String type,
    String accountNumber,
    double balance,
    int userId,
  ) async {
    var url = Uri.parse(Endpoints.createAccountUrl());

    final body = jsonEncode({
      'name': name,
      'type': type,
      'accountNumber': accountNumber,
      'balance': balance,
      'userId': userId,
    });

    try {
      final response = await http.post(url, headers: headers, body: body);

      if (response.statusCode == 201) {
        print("User created successfully!");
      } else {
        print('Failed to create user: ${response.body}');
      }
    } catch (e) {
      print("Error: $e");
    }
  }

  Future<void> updateAccount(
    int accountId,
    int userId, {
    String? name,
    String? accountNumber,
  }) async {
    var url = Uri.parse(Endpoints.updateAccountUrl(accountId));

    try {
      final response = await http.patch(
        url,
        headers: headers,
        body: jsonEncode({
          'userId': userId,
          'name': name,
          'accountNumber': accountNumber,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to update account: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error updating account: $e");
    }
  }

  Future<void> deleteAccount(int accountId, int userId) async {
    var url = Uri.parse(Endpoints.deleteAccountUrl(accountId, userId));

    try {
      final response = await http.delete(url, headers: headers);

      if (response.statusCode != 204) {
        throw Exception("Failed to delete account: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error deleting account: $e");
    }
  }

  Future<List<Transaction>> getTransactions(int accountId) async {
    // Type it properly
    try {
      var url = Uri.parse(Endpoints.getTransactionsUrl(accountId));
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Should be 200 for GET, not 201
        final List<dynamic> fetchedTransactions = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        // Map to Transaction objects
        List<Transaction> transactions = fetchedTransactions
            .map((json) => Transaction.fromJson(json))
            .toList();

        // Sort by date (newest first is more common for transactions)
        transactions.sort((a, b) => b.date.compareTo(a.date));

        return transactions;
      } else {
        print("Failed to fetch transactions: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      throw Exception("Error fetching transactions: $e");
    }
  }

  // In util/https_methods.dart
  Future<void> createTransaction(
    int userId,
    int accountId,
    DateTime date,
    String description,
    String merchant,
    double amount,
    String type,
    int categoryId, {
    int? incomeSourceId,
  }) async {
    try {
      var url = Uri.parse(Endpoints.createTransactionUrl());

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userId,
          "accountId": accountId,
          "date": DateFormat('yyyy-MM-dd').format(date),
          "description": description,
          "merchant": merchant,
          "amount": amount,
          "type": type,
          "categoryId": categoryId,
          "incomeSourceId": incomeSourceId,
        }),
      );

      if (response.statusCode != 201) {
        throw Exception("Failed to create transaction: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error creating transaction: $e");
    }
  }

  Future<void> updateTransaction(
    int transactionId,
    int userId, {
    int? accountId,
    DateTime? date,
    String? description,
    String? merchant,
    double? amount,
    String? type,
    int? categoryId,
    int? incomeSourceId,
  }) async {
    try {
      var url = Uri.parse(Endpoints.updateTransactionUrl(transactionId));

      final response = await http.patch(
        url,
        headers: headers,
        body: jsonEncode({
          "userId": userId,
          "accountId": accountId,
          "date": date != null ? DateFormat('yyyy-MM-dd').format(date) : null,
          "description": description,
          "merchant": merchant,
          "amount": amount,
          "type": type,
          "categoryId": categoryId,
          "incomeSourceId": incomeSourceId,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to update transaction: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error updating transaction: $e");
    }
  }

  Future<void> deleteTransaction(int transactionId, int userId) async {
    try {
      var url = Uri.parse(Endpoints.deleteTransactionUrl(transactionId, userId));
      final response = await http.delete(url, headers: headers);

      if (response.statusCode != 204) {
        throw Exception("Failed to delete transaction: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error deleting transaction: $e");
    }
  }

  // In util/https_methods.dart
  Future<BudgetStatus?> getBudgetStatus(int budgetId) async {
    try {
      var url = Uri.parse(Endpoints.getBudgetStatusUrl(budgetId));
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(
          utf8.decode(response.bodyBytes),
        );
        return BudgetStatus.fromJson(data);
      } else {
        throw Exception(
          "Failed to fetch budget status: ${response.statusCode}",
        );
      }
    } catch (e) {
      print("Error fetching budget status: $e");
      return null;
    }
  }

  Future<List<Transaction>> getBudgetTransactions(int budgetId) async {
    try {
      var url = Uri.parse(Endpoints.getBudgetTransactionsUrl(budgetId));
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final List<dynamic> fetchedTransactions = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        return fetchedTransactions
            .map((json) => Transaction.fromJson(json))
            .toList();
      } else {
        throw Exception(
          "Failed to fetch budget transactions: ${response.statusCode}",
        );
      }
    } catch (e) {
      print("Error fetching budget transactions: $e");
      return [];
    }
  }

  Future<List<Transaction>> getRecentTransactions(int userId) async {
    // Type it properly
    try {
      var url = Uri.parse(Endpoints.getRecentTransactionsUrl(userId));
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // Should be 200 for GET, not 201
        final List<dynamic> fetchedTransactions = jsonDecode(
          utf8.decode(response.bodyBytes),
        );

        // Map to Transaction objects
        List<Transaction> transactions = fetchedTransactions
            .map((json) => Transaction.fromJson(json))
            .toList();

        // Sort by date (newest first is more common for transactions)
        transactions.sort((a, b) => b.date.compareTo(a.date));

        return transactions;
      } else {
        print("Failed to fetch recent transactions: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      throw Exception("Error fetching recent transactions: $e");
    }
  }

  // In util/https_methods.dart
  Future<void> createBudget(
    int userId,
    String name,
    double limitAmount,
    String period,
    DateTime startDate,
    DateTime endDate,
    int categoryId,
  ) async {
    try {
      var url = Uri.parse(Endpoints.createBudgetUrl());

      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": name,
          "limitAmount": limitAmount,
          "period": period,
          "startDate": DateFormat('yyyy-MM-dd').format(startDate),
          "endDate": DateFormat('yyyy-MM-dd').format(endDate),
          "userId": userId,
          "categoryId": categoryId,
        }),
      );

      if (response.statusCode != 201) {
        throw Exception("Failed to create budget: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error creating budget: $e");
    }
  }

  Future<void> updateBudget(
    int budgetId,
    int userId, {
    String? name,
    double? limitAmount,
    String? period,
    DateTime? startDate,
    DateTime? endDate,
    int? categoryId,
  }) async {
    try {
      var url = Uri.parse(Endpoints.updateBudgetUrl(budgetId));

      final response = await http.patch(
        url,
        headers: headers,
        body: jsonEncode({
          "userId": userId,
          "name": name,
          "limitAmount": limitAmount,
          "period": period,
          "startDate": startDate != null
              ? DateFormat('yyyy-MM-dd').format(startDate)
              : null,
          "endDate": endDate != null
              ? DateFormat('yyyy-MM-dd').format(endDate)
              : null,
          "categoryId": categoryId,
        }),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to update budget: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error updating budget: $e");
    }
  }

  Future<void> deleteBudget(int budgetId, int userId) async {
    try {
      var url = Uri.parse(Endpoints.deleteBudgetUrl(budgetId, userId));
      final response = await http.delete(url, headers: headers);

      if (response.statusCode != 204) {
        throw Exception("Failed to delete budget: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error deleting budget: $e");
    }
  }

  /// Returns null when income has not been set yet (404).
  Future<IncomeSettings?> getIncomeSettings(int userId) async {
    try {
      final url = Uri.parse(Endpoints.incomeSettingsUrl());
      final response = await http.get(
        url,
        headers: {...headers, 'X-User-Id': '$userId'},
      );

      if (response.statusCode == 200) {
        return IncomeSettings.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)),
        );
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception("Failed to fetch income settings: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error fetching income settings: $e");
    }
  }

  Future<IncomeSettings> saveIncomeSettings(
    int userId,
    double annualGross,
    double monthlyTakeHome,
  ) async {
    try {
      final url = Uri.parse(Endpoints.incomeSettingsUrl());
      final response = await http.put(
        url,
        headers: {...headers, 'X-User-Id': '$userId'},
        body: jsonEncode({
          "annualGross": annualGross,
          "monthlyTakeHome": monthlyTakeHome,
        }),
      );

      if (response.statusCode == 200) {
        return IncomeSettings.fromJson(
          jsonDecode(utf8.decode(response.bodyBytes)),
        );
      } else {
        throw Exception("Failed to save income settings: ${response.statusCode}");
      }
    } catch (e) {
      throw Exception("Error saving income settings: $e");
    }
  }

  Future<List<IncomeSource>> getIncomeSources(int userId) async {
    final response = await http.get(
      Uri.parse(Endpoints.incomeSourcesUrl()),
      headers: {...headers, 'X-User-Id': '$userId'},
    );
    if (response.statusCode != 200) {
      throw HttpStatusException(
        response.statusCode,
        "Failed to fetch income sources",
      );
    }
    final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
    return data.map((json) => IncomeSource.fromJson(json)).toList();
  }

  Future<IncomeSource> createIncomeSource(int userId, String name) async {
    final response = await http.post(
      Uri.parse(Endpoints.incomeSourcesUrl()),
      headers: {...headers, 'X-User-Id': '$userId'},
      body: jsonEncode({"name": name}),
    );
    if (response.statusCode != 201) {
      throw HttpStatusException(
        response.statusCode,
        "Failed to create income source",
      );
    }
    return IncomeSource.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  Future<IncomeSource> renameIncomeSource(
    int userId,
    int sourceId,
    String name,
  ) async {
    final response = await http.patch(
      Uri.parse(Endpoints.incomeSourceUrl(sourceId)),
      headers: {...headers, 'X-User-Id': '$userId'},
      body: jsonEncode({"name": name}),
    );
    if (response.statusCode != 200) {
      throw HttpStatusException(
        response.statusCode,
        "Failed to rename income source",
      );
    }
    return IncomeSource.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  Future<void> deleteIncomeSource(int userId, int sourceId) async {
    final response = await http.delete(
      Uri.parse(Endpoints.incomeSourceUrl(sourceId)),
      headers: {...headers, 'X-User-Id': '$userId'},
    );
    if (response.statusCode != 204) {
      throw HttpStatusException(
        response.statusCode,
        "Failed to delete income source",
      );
    }
  }
}
