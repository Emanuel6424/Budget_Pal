package budgetpal.income;

import java.util.List;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import budgetpal.income.IncomeSourceController.IncomeSourceRequest;
import budgetpal.income.IncomeSourceController.IncomeSourceResponse;
import budgetpal.user.User;
import budgetpal.user.UserRepository;

@Service
public class IncomeSourceService {

    private final IncomeSourceRepository incomeSourceRepository;
    private final UserRepository userRepository;

    public IncomeSourceService(IncomeSourceRepository incomeSourceRepository, UserRepository userRepository) {
        this.incomeSourceRepository = incomeSourceRepository;
        this.userRepository = userRepository;
    }

    public List<IncomeSourceResponse> list(Integer userId) {
        return incomeSourceRepository.findByUserIdOrderByNameAsc(userId).stream()
                .map(this::toResponse)
                .toList();
    }

    @Transactional
    public IncomeSourceResponse create(Integer userId, IncomeSourceRequest request) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Unknown user"));
        String name = request.name().trim();
        if (incomeSourceRepository.existsByUserIdAndName(userId, name))
            throw duplicate();

        IncomeSource source = new IncomeSource();
        source.setUser(user);
        source.setName(name);
        return toResponse(saveOrConflict(source));
    }

    @Transactional
    public IncomeSourceResponse rename(Integer userId, Integer sourceId, IncomeSourceRequest request) {
        IncomeSource source = findOwned(userId, sourceId);
        String name = request.name().trim();
        if (incomeSourceRepository.existsByUserIdAndNameAndIdNot(userId, name, sourceId))
            throw duplicate();

        source.setName(name);
        return toResponse(saveOrConflict(source));
    }

    // Transactions that used this source are untagged by the FK (ON DELETE SET NULL).
    @Transactional
    public void delete(Integer userId, Integer sourceId) {
        incomeSourceRepository.delete(findOwned(userId, sourceId));
    }

    // 404 for a source that does not exist or belongs to another user (same answer, no leak).
    public IncomeSource findOwned(Integer userId, Integer sourceId) {
        return incomeSourceRepository.findByIdAndUserId(sourceId, userId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Income source not found"));
    }

    private IncomeSource saveOrConflict(IncomeSource source) {
        try {
            return incomeSourceRepository.saveAndFlush(source);
        } catch (DataIntegrityViolationException e) {
            throw duplicate();
        }
    }

    private ResponseStatusException duplicate() {
        return new ResponseStatusException(HttpStatus.CONFLICT, "Income source name already exists");
    }

    private IncomeSourceResponse toResponse(IncomeSource source) {
        return new IncomeSourceResponse(source.getId(), source.getName());
    }
}
