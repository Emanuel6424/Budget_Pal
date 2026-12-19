package budgetpal.income;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

@RestController
@RequestMapping("api/income/sources")
public class IncomeSourceController {

    private final IncomeSourceService incomeSourceService;

    public static record IncomeSourceRequest(
            @NotBlank @Size(max = 255) String name) {
    }

    public static record IncomeSourceResponse(
            Integer id,
            String name) {
    }

    public IncomeSourceController(IncomeSourceService incomeSourceService) {
        this.incomeSourceService = incomeSourceService;
    }

    // TODO(auth): No JWT yet. The caller is identified by the X-User-Id header, used only
    // in these methods, so the JWT principal can replace it here. Never take the user from body/path.
    @GetMapping
    public ResponseEntity<List<IncomeSourceResponse>> list(@RequestHeader("X-User-Id") Integer userId) {
        return ResponseEntity.ok(incomeSourceService.list(userId));
    }

    @PostMapping
    public ResponseEntity<IncomeSourceResponse> create(
            @RequestHeader("X-User-Id") Integer userId,
            @Valid @RequestBody IncomeSourceRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(incomeSourceService.create(userId, request));
    }

    @PatchMapping("/{sourceId}")
    public ResponseEntity<IncomeSourceResponse> rename(
            @RequestHeader("X-User-Id") Integer userId,
            @PathVariable Integer sourceId,
            @Valid @RequestBody IncomeSourceRequest request) {
        return ResponseEntity.ok(incomeSourceService.rename(userId, sourceId, request));
    }

    @DeleteMapping("/{sourceId}")
    public ResponseEntity<Void> delete(
            @RequestHeader("X-User-Id") Integer userId,
            @PathVariable Integer sourceId) {
        incomeSourceService.delete(userId, sourceId);
        return ResponseEntity.noContent().build();
    }
}
