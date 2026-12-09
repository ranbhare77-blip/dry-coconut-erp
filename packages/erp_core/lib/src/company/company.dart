import 'package:meta/meta.dart';

import '../accounting/gst.dart';

/// Whether a party is a customer, a supplier, or both.
enum PartyKind {
  customer('customer'),
  supplier('supplier');

  const PartyKind(this.code);

  final String code;

  static PartyKind fromCode(String code) => values.firstWhere(
    (kind) => kind.code == code,
    orElse: () => PartyKind.customer,
  );
}

/// The quantity unit a product is priced and valued in.
///
/// Transactions still record KG, pieces and bags independently; this unit only
/// controls which quantity carries the rate and stock valuation for the item.
enum StockUnit {
  kg('kg'),
  pieces('pieces'),
  bags('bags');

  const StockUnit(this.code);

  final String code;

  static StockUnit fromCode(String code) => values.firstWhere(
    (unit) => unit.code == code,
    orElse: () => StockUnit.kg,
  );
}

/// Legal and tax identity of the trading business.
@immutable
final class CompanyProfile {
  const CompanyProfile({
    required this.legalName,
    required this.tradeName,
    required this.gstin,
    required this.pan,
    required this.addressLine1,
    required this.addressLine2,
    required this.city,
    required this.state,
    required this.stateCode,
    required this.pincode,
    required this.phone,
    required this.email,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankIfsc,
    required this.allowNegativeStock,
    required this.updatedAt,
  });

  static const CompanyProfile empty = CompanyProfile(
    legalName: '',
    tradeName: '',
    gstin: '',
    pan: '',
    addressLine1: '',
    addressLine2: '',
    city: '',
    state: '',
    stateCode: '',
    pincode: '',
    phone: '',
    email: '',
    bankName: '',
    bankAccountNumber: '',
    bankIfsc: '',
    allowNegativeStock: false,
    updatedAt: null,
  );

  final String legalName;
  final String tradeName;
  final String gstin;
  final String pan;
  final String addressLine1;
  final String addressLine2;
  final String city;
  final String state;
  final String stateCode;
  final String pincode;
  final String phone;
  final String email;
  final String bankName;
  final String bankAccountNumber;
  final String bankIfsc;
  final bool allowNegativeStock;
  final DateTime? updatedAt;

  bool get isConfigured => legalName.trim().isNotEmpty && stateCode.length == 2;

  String get displayName =>
      tradeName.trim().isNotEmpty ? tradeName.trim() : legalName.trim();

  String get fullAddress {
    final parts = <String>[
      addressLine1,
      addressLine2,
      city,
      state,
      pincode,
    ].where((part) => part.trim().isNotEmpty).toList(growable: false);
    return parts.join(', ');
  }

  bool isInterState(String? partyStateCode) {
    if (partyStateCode == null || partyStateCode.trim().isEmpty) {
      return false;
    }
    return partyStateCode.trim() != stateCode.trim();
  }

  CompanyProfile copyWith({
    String? legalName,
    String? tradeName,
    String? gstin,
    String? pan,
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? stateCode,
    String? pincode,
    String? phone,
    String? email,
    String? bankName,
    String? bankAccountNumber,
    String? bankIfsc,
    bool? allowNegativeStock,
    DateTime? updatedAt,
  }) {
    return CompanyProfile(
      legalName: legalName ?? this.legalName,
      tradeName: tradeName ?? this.tradeName,
      gstin: gstin ?? this.gstin,
      pan: pan ?? this.pan,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      state: state ?? this.state,
      stateCode: stateCode ?? this.stateCode,
      pincode: pincode ?? this.pincode,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      bankName: bankName ?? this.bankName,
      bankAccountNumber: bankAccountNumber ?? this.bankAccountNumber,
      bankIfsc: bankIfsc ?? this.bankIfsc,
      allowNegativeStock: allowNegativeStock ?? this.allowNegativeStock,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A customer or supplier master record.
@immutable
final class Party {
  const Party({
    required this.id,
    required this.kind,
    required this.code,
    required this.name,
    required this.phone,
    required this.email,
    required this.gstin,
    required this.pan,
    required this.address,
    required this.city,
    required this.state,
    required this.stateCode,
    required this.pincode,
    required this.creditDays,
    required this.openingBalancePaise,
    required this.openingBalanceDate,
    required this.isActive,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final PartyKind kind;
  final String code;
  final String name;
  final String phone;
  final String email;
  final String gstin;
  final String pan;
  final String address;
  final String city;
  final String state;
  final String stateCode;
  final String pincode;
  final int creditDays;
  final int openingBalancePaise;
  final DateTime openingBalanceDate;
  final bool isActive;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isCustomer => kind == PartyKind.customer;

  bool get isCustomerParty => kind == PartyKind.customer;

  bool get isSupplierParty => kind == PartyKind.supplier;

  String get displayCode => code.trim().isEmpty ? name : code;

  Party copyWith({
    PartyKind? kind,
    String? code,
    String? name,
    String? phone,
    String? email,
    String? gstin,
    String? pan,
    String? address,
    String? city,
    String? state,
    String? stateCode,
    String? pincode,
    int? creditDays,
    int? openingBalancePaise,
    DateTime? openingBalanceDate,
    bool? isActive,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Party(
      id: id,
      kind: kind ?? this.kind,
      code: code ?? this.code,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      gstin: gstin ?? this.gstin,
      pan: pan ?? this.pan,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      stateCode: stateCode ?? this.stateCode,
      pincode: pincode ?? this.pincode,
      creditDays: creditDays ?? this.creditDays,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      openingBalanceDate: openingBalanceDate ?? this.openingBalanceDate,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A traded coconut product or grade.
@immutable
final class Product {
  const Product({
    required this.id,
    required this.code,
    required this.name,
    required this.category,
    required this.hsnCode,
    required this.gstRateBasisPoints,
    required this.unit,
    required this.purchaseRatePaise,
    required this.saleRatePaise,
    required this.reorderKg,
    required this.reorderPieces,
    required this.reorderBags,
    required this.isActive,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final String category;
  final String hsnCode;
  final int gstRateBasisPoints;
  final StockUnit unit;
  final int purchaseRatePaise;
  final int saleRatePaise;
  final double reorderKg;
  final double reorderPieces;
  final double reorderBags;
  final bool isActive;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  GstRate get gstRate => GstRate.basisPoints(gstRateBasisPoints);

  Product copyWith({
    String? code,
    String? name,
    String? category,
    String? hsnCode,
    int? gstRateBasisPoints,
    StockUnit? unit,
    int? purchaseRatePaise,
    int? saleRatePaise,
    double? reorderKg,
    double? reorderPieces,
    double? reorderBags,
    bool? isActive,
    String? notes,
    DateTime? updatedAt,
  }) {
    return Product(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      category: category ?? this.category,
      hsnCode: hsnCode ?? this.hsnCode,
      gstRateBasisPoints: gstRateBasisPoints ?? this.gstRateBasisPoints,
      unit: unit ?? this.unit,
      purchaseRatePaise: purchaseRatePaise ?? this.purchaseRatePaise,
      saleRatePaise: saleRatePaise ?? this.saleRatePaise,
      reorderKg: reorderKg ?? this.reorderKg,
      reorderPieces: reorderPieces ?? this.reorderPieces,
      reorderBags: reorderBags ?? this.reorderBags,
      isActive: isActive ?? this.isActive,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// A godown or storage location.
@immutable
final class Warehouse {
  const Warehouse({
    required this.id,
    required this.code,
    required this.name,
    required this.address,
    required this.isDefault,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String code;
  final String name;
  final String address;
  final bool isDefault;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  Warehouse copyWith({
    String? code,
    String? name,
    String? address,
    bool? isDefault,
    bool? isActive,
    DateTime? updatedAt,
  }) {
    return Warehouse(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      address: address ?? this.address,
      isDefault: isDefault ?? this.isDefault,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
