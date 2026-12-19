package budgetpal.income;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

@RestController
@RequestMapping("api/income/plans")
public class IncomePlanController {

    private final IncomePlanService incomePlanService;

    public static record IncomePlanRequest(
            @NotNull Integer incomeSourceId,
            @NotNull @Pattern(regexp = "\\d{4}-(0[1-9]|1[0-2])") String month,
            @NotNull @DecimalMin("0.00") @Digits(integer = 17, fraction = 2) BigDecimal expectedAmount,
            @NotNull LocalDate expectedDate) {
    }

    public static record IncomePlanResponse(
            Integer id,
            Integer incomeSourceId,
            String month,
            BigDecimal expectedAmount,
            LocalDate expectedDate) {
    }

    // sourceId is null (name "Unassigned") for INCOME transactions that have no source.
    public static record IncomeMonthRow(
            Integer sourceId,
            String sourceName,
            BigDecimal budgetedAmount,
            LocalDate expectedDate,
            BigDecimal actualAmount) {
    }

    public static record IncomeMonthResponse(
            String month,
            List<IncomeMonthRow> rows,
            BigDecimal totalBudgeted,
            BigDecimal totalActual) {
    }

    public IncomePlanController(IncomePlanService incomePlanService) {
        this.incomePlanService = incomePlanService;
    }

    // TODO(auth): No JWT yet. The caller is identified by the X-User-Id header, used only
    // in these methods, so the JWT principal can replace it here. Never take the user from body/path.
    @GetMapping
    public ResponseEntity<IncomeMonthResponse> getMonth(
            @RequestHeader("X-User-Id") Integer userId,
            @RequestParam String month) {
        return ResponseEntity.ok(incomePlanService.getMonth(userId, month));
    }

    @PutMapping
    public ResponseEntity<IncomePlanResponse> upsert(
            @RequestHeader("X-User-Id") Integer userId,
            @Valid @RequestBody IncomePlanRequest request) {
        return ResponseEntity.ok(incomePlanService.upsert(userId, request));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @RequestHeader("X-User-Id") Integer userId,
            @PathVariable Integer id) {
        incomePlanService.delete(userId, id);
        return ResponseEntity.noContent().build();
    }
}
