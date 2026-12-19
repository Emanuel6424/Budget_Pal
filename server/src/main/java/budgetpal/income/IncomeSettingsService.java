package budgetpal.income;

import java.math.BigDecimal;
import java.math.RoundingMode;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import budgetpal.income.IncomeSettingsController.IncomeSettingsRequest;
import budgetpal.income.IncomeSettingsController.IncomeSettingsResponse;
import budgetpal.user.User;
import budgetpal.user.UserRepository;

@Service
public class IncomeSettingsService {

    private static final BigDecimal MONTHS_PER_YEAR = BigDecimal.valueOf(12);

    private final IncomeSettingsRepository incomeSettingsRepository;
    private final UserRepository userRepository;

    public IncomeSettingsService(IncomeSettingsRepository incomeSettingsRepository,
            UserRepository userRepository) {
        this.incomeSettingsRepository = incomeSettingsRepository;
        this.userRepository = userRepository;
    }

    public IncomeSettingsResponse get(Integer userId) {
        IncomeSettings settings = incomeSettingsRepository.findByUserId(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Income not set"));
        return toResponse(settings);
    }

    // Writes only income_settings. Never touches transactions, budgets or accounts.
    @Transactional
    public IncomeSettingsResponse upsert(Integer userId, IncomeSettingsRequest request) {
        IncomeSettings settings = incomeSettingsRepository.findByUserId(userId).orElseGet(() -> {
            User user = userRepository.findById(userId)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Unknown user"));
            IncomeSettings created = new IncomeSettings();
            created.setUser(user);
            return created;
        });
        settings.setAnnualGross(request.annualGross());
        settings.setMonthlyTakeHome(request.monthlyTakeHome());
        return toResponse(incomeSettingsRepository.save(settings));
    }

    public IncomeSettingsResponse toResponse(IncomeSettings settings) {
        BigDecimal monthlyGross = settings.getAnnualGross().divide(MONTHS_PER_YEAR, 2, RoundingMode.HALF_UP);
        return new IncomeSettingsResponse(settings.getAnnualGross(), monthlyGross, settings.getMonthlyTakeHome());
    }
}
