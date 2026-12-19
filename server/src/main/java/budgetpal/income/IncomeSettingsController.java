package budgetpal.income;

import java.math.BigDecimal;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

@RestController
@RequestMapping("api/income/settings")
public class IncomeSettingsController {

    private final IncomeSettingsService incomeSettingsService;

    // monthlyGross is intentionally absent: it is computed, never accepted.
    public static record IncomeSettingsRequest(
            @NotNull @DecimalMin("0.00") @Digits(integer = 17, fraction = 2) BigDecimal annualGross,
            @NotNull @DecimalMin("0.00") @Digits(integer = 17, fraction = 2) BigDecimal monthlyTakeHome) {
    }

    public static record IncomeSettingsResponse(
            BigDecimal annualGross,
            BigDecimal monthlyGross,
            BigDecimal monthlyTakeHome) {
    }

    public IncomeSettingsController(IncomeSettingsService incomeSettingsService) {
        this.incomeSettingsService = incomeSettingsService;
    }

    // TODO(auth): No JWT yet. The caller is identified by the X-User-Id header, used only
    // in these two methods, so the JWT principal can replace it here. Never take the user from body/path.
    @GetMapping
    public ResponseEntity<IncomeSettingsResponse> getIncomeSettings(
            @RequestHeader("X-User-Id") Integer userId) {
        return ResponseEntity.ok(incomeSettingsService.get(userId));
    }

    @PutMapping
    public ResponseEntity<IncomeSettingsResponse> putIncomeSettings(
            @RequestHeader("X-User-Id") Integer userId,
            @Valid @RequestBody IncomeSettingsRequest request) {
        return ResponseEntity.ok(incomeSettingsService.upsert(userId, request));
    }
}
