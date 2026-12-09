import 'package:meta/meta.dart';

import '../accounting/money.dart';

/// The four trading document flows.
enum DocumentType {
  purchase('purchase'),
  sale('sale'),
  purchaseReturn('purchase_return'),
  saleReturn('sale_return');

  const DocumentType(this.code);

  final String code;

  bool get isPurchase => this == purchase || this == purchaseReturn;

  bool get isSale => this == sale || this == saleReturn;

  bool get isReturn => this == purchaseReturn || this == saleReturn;

  bool get increasesStock => this == purchase || this == saleReturn;

  static DocumentType fromCode(String code) => values.firstWhere(
    (type) => type.code == code,
    orElse: () => DocumentType.purchase,
  );
}

enum DocumentStatus {
  draft('draft'),
  pendingApproval('pending_approval'),
  approved('approved'),
  rejected('rejected'),
  cancelled('cancelled');

  const DocumentStatus(this.code);

  final String code;

  bool get isOpen =>
      this == draft || this == pendingApproval || this == rejected;

  static DocumentStatus fromCode(String code) => values.firstWhere(
    (status) => status.code == code,
    orElse: () => DocumentStatus.draft,
  );
}

/// Editable values of one invoice line, before tax is computed.
@immutable
final class DocumentLineInput {
  const DocumentLineInput({
    required this.productId,
    required this.description,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.ratePaise,
    this.discountPaise = 0,
    required this.gstRateBasisPoints,
  });

  final String productId;
  final String description;
  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final int ratePaise;
  final int discountPaise;
  final int gstRateBasisPoints;

  double primaryQuantity(int productUnitIndex) {
    return switch (productUnitIndex) {
      1 => qtyPieces,
      2 => qtyBags,
      _ => qtyKg,
    };
  }
}

/// A value-exact line after GST and discount calculation.
@immutable
final class DocumentLine {
  const DocumentLine({
    required this.productId,
    required this.description,
    required this.qtyKg,
    required this.qtyPieces,
    required this.qtyBags,
    required this.ratePaise,
    required this.discountPaise,
    required this.taxablePaise,
    required this.gstRateBasisPoints,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.totalPaise,
  });

  final String productId;
  final String description;
  final double qtyKg;
  final double qtyPieces;
  final double qtyBags;
  final int ratePaise;
  final int discountPaise;
  final int taxablePaise;
  final int gstRateBasisPoints;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int totalPaise;

  Money get taxable => Money.fromPaise(taxablePaise);
  Money get total => Money.fromPaise(totalPaise);
  Money get tax => Money.fromPaise(cgstPaise + sgstPaise + igstPaise);
}

/// Totals for a complete document.
@immutable
final class DocumentCalculation {
  const DocumentCalculation({
    required this.lines,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.taxablePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.roundOffPaise,
    required this.totalPaise,
  });

  final List<DocumentLine> lines;
  final int subtotalPaise;
  final int discountPaise;
  final int taxablePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int roundOffPaise;
  final int totalPaise;

  Money get total => Money.fromPaise(totalPaise);
  Money get subtotal => Money.fromPaise(subtotalPaise);
  Money get tax => Money.fromPaise(cgstPaise + sgstPaise + igstPaise);
}

/// Computes GST-exact line and document totals.
///
/// Quantities are never converted between KG, pieces and bags. The rate is per
/// primary unit of the product, and the primary quantity is supplied by the
/// caller through [primaryUnitIndex] (0 KG, 1 pieces, 2 bags).
DocumentCalculation calculateDocument({
  required List<DocumentLineInput> lines,
  required bool isInterState,
  required int Function(String productId) primaryUnitIndex,
}) {
  final calculated = <DocumentLine>[];
  var subtotal = 0;
  var discountTotal = 0;
  var taxableTotal = 0;
  var cgstTotal = 0;
  var sgstTotal = 0;
  var igstTotal = 0;

  for (final line in lines) {
    if (line.productId.trim().isEmpty) {
      throw const FormatException('A product is required on every line.');
    }
    if (line.qtyKg < 0 || line.qtyPieces < 0 || line.qtyBags < 0) {
      throw const FormatException('Quantities cannot be negative.');
    }
    if (line.ratePaise < 0) {
      throw const FormatException('A rate cannot be negative.');
    }
    if (line.discountPaise < 0) {
      throw const FormatException('A discount cannot be negative.');
    }
    if (line.gstRateBasisPoints < 0 || line.gstRateBasisPoints > 10000) {
      throw const FormatException('The GST rate is not valid.');
    }

    final primaryQty = line.primaryQuantity(primaryUnitIndex(line.productId));
    if (primaryQty <= 0) {
      throw const FormatException(
        'Enter the quantity in the product unit for every line.',
      );
    }
    if (line.ratePaise == 0) {
      throw const FormatException('Enter a rate for every line.');
    }

    final grossPaise = (primaryQty * line.ratePaise).round();
    if (line.discountPaise > grossPaise) {
      throw const FormatException(
        'A line discount cannot exceed the line value.',
      );
    }
    final taxablePaise = grossPaise - line.discountPaise;
    final taxPaise = _roundMultiplyDivide(
      taxablePaise,
      line.gstRateBasisPoints,
      10000,
    );
    final int cgst;
    final int sgst;
    final int igst;
    if (isInterState) {
      cgst = 0;
      sgst = 0;
      igst = taxPaise;
    } else {
      cgst = taxPaise ~/ 2;
      sgst = taxPaise - cgst;
      igst = 0;
    }

    final lineTotal = taxablePaise + taxPaise;
    calculated.add(
      DocumentLine(
        productId: line.productId,
        description: line.description.trim(),
        qtyKg: line.qtyKg,
        qtyPieces: line.qtyPieces,
        qtyBags: line.qtyBags,
        ratePaise: line.ratePaise,
        discountPaise: line.discountPaise,
        taxablePaise: taxablePaise,
        gstRateBasisPoints: line.gstRateBasisPoints,
        cgstPaise: cgst,
        sgstPaise: sgst,
        igstPaise: igst,
        totalPaise: lineTotal,
      ),
    );
    subtotal += grossPaise;
    discountTotal += line.discountPaise;
    taxableTotal += taxablePaise;
    cgstTotal += cgst;
    sgstTotal += sgst;
    igstTotal += igst;
  }

  if (calculated.isEmpty) {
    throw const FormatException('Add at least one invoice line.');
  }

  final exactTotal = taxableTotal + cgstTotal + sgstTotal + igstTotal;
  final roundedTotal = ((exactTotal + 50) ~/ 100) * 100;
  final roundOff = roundedTotal - exactTotal;

  return DocumentCalculation(
    lines: calculated,
    subtotalPaise: subtotal,
    discountPaise: discountTotal,
    taxablePaise: taxableTotal,
    cgstPaise: cgstTotal,
    sgstPaise: sgstTotal,
    igstPaise: igstTotal,
    roundOffPaise: roundOff,
    totalPaise: roundedTotal,
  );
}

int _roundMultiplyDivide(int value, int multiplier, int divisor) {
  final numerator = value * multiplier;
  final half = divisor ~/ 2;
  if (numerator >= 0) {
    return (numerator + half) ~/ divisor;
  }
  return -((-numerator + half) ~/ divisor);
}

/// A purchase, sale or return document.
@immutable
final class TradingDocument {
  const TradingDocument({
    required this.id,
    required this.type,
    required this.status,
    required this.documentNumber,
    required this.partyId,
    required this.warehouseId,
    required this.date,
    required this.dueDate,
    required this.referenceNumber,
    required this.placeOfSupplyStateCode,
    required this.subtotalPaise,
    required this.discountPaise,
    required this.taxablePaise,
    required this.cgstPaise,
    required this.sgstPaise,
    required this.igstPaise,
    required this.roundOffPaise,
    required this.totalPaise,
    required this.notes,
    required this.originalDocumentId,
    required this.createdById,
    required this.createdByName,
    required this.approvedById,
    required this.approvedByName,
    required this.approvedAt,
    required this.cancellationReason,
    required this.createdAt,
    required this.updatedAt,
    required this.lines,
    this.partyName = '',
    this.warehouseName = '',
    this.originalDocumentNumber,
    this.allocatedPaise = 0,
  });

  final String id;
  final DocumentType type;
  final DocumentStatus status;
  final String? documentNumber;
  final String partyId;
  final String warehouseId;
  final DateTime date;
  final DateTime dueDate;
  final String referenceNumber;
  final String placeOfSupplyStateCode;
  final int subtotalPaise;
  final int discountPaise;
  final int taxablePaise;
  final int cgstPaise;
  final int sgstPaise;
  final int igstPaise;
  final int roundOffPaise;
  final int totalPaise;
  final String notes;
  final String? originalDocumentId;
  final String createdById;
  final String createdByName;
  final String? approvedById;
  final String? approvedByName;
  final DateTime? approvedAt;
  final String? cancellationReason;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<DocumentLine> lines;

  // Joined display values, populated by list queries.
  final String partyName;
  final String warehouseName;
  final String? originalDocumentNumber;

  /// Amount already settled through receipts or payments.
  final int allocatedPaise;

  Money get total => Money.fromPaise(totalPaise);
  Money get outstanding => Money.fromPaise(totalPaise - allocatedPaise);
  Money get tax => Money.fromPaise(cgstPaise + sgstPaise + igstPaise);

  bool get isEditable =>
      status == DocumentStatus.draft || status == DocumentStatus.rejected;

  String get displayNumber =>
      documentNumber ?? 'Draft · ${id.substring(0, id.length.clamp(0, 8))}';

  TradingDocument copyWith({
    DocumentType? type,
    DocumentStatus? status,
    String? documentNumber,
    String? partyId,
    String? warehouseId,
    DateTime? date,
    DateTime? dueDate,
    String? referenceNumber,
    String? placeOfSupplyStateCode,
    int? subtotalPaise,
    int? discountPaise,
    int? taxablePaise,
    int? cgstPaise,
    int? sgstPaise,
    int? igstPaise,
    int? roundOffPaise,
    int? totalPaise,
    String? notes,
    String? originalDocumentId,
    String? approvedById,
    String? approvedByName,
    DateTime? approvedAt,
    String? cancellationReason,
    DateTime? updatedAt,
    List<DocumentLine>? lines,
    String? partyName,
    String? warehouseName,
  }) {
    return TradingDocument(
      id: id,
      type: type ?? this.type,
      status: status ?? this.status,
      documentNumber: documentNumber ?? this.documentNumber,
      partyId: partyId ?? this.partyId,
      warehouseId: warehouseId ?? this.warehouseId,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      referenceNumber: referenceNumber ?? this.referenceNumber,
      placeOfSupplyStateCode:
          placeOfSupplyStateCode ?? this.placeOfSupplyStateCode,
      subtotalPaise: subtotalPaise ?? this.subtotalPaise,
      discountPaise: discountPaise ?? this.discountPaise,
      taxablePaise: taxablePaise ?? this.taxablePaise,
      cgstPaise: cgstPaise ?? this.cgstPaise,
      sgstPaise: sgstPaise ?? this.sgstPaise,
      igstPaise: igstPaise ?? this.igstPaise,
      roundOffPaise: roundOffPaise ?? this.roundOffPaise,
      totalPaise: totalPaise ?? this.totalPaise,
      notes: notes ?? this.notes,
      originalDocumentId: originalDocumentId ?? this.originalDocumentId,
      createdById: createdById,
      createdByName: createdByName,
      approvedById: approvedById ?? this.approvedById,
      approvedByName: approvedByName ?? this.approvedByName,
      approvedAt: approvedAt ?? this.approvedAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lines: lines ?? this.lines,
      partyName: partyName ?? this.partyName,
      warehouseName: warehouseName ?? this.warehouseName,
      originalDocumentNumber: originalDocumentNumber,
      allocatedPaise: allocatedPaise,
    );
  }
}
