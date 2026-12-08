using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using StudentActivityPortal.Api.Data;
using StudentActivityPortal.Api.Dtos.Activities;
using StudentActivityPortal.Api.Models.Entities;

namespace StudentActivityPortal.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ActivityCategoriesController : ControllerBase
{
    private readonly ApplicationDbContext _context;

    public ActivityCategoriesController(ApplicationDbContext context)
    {
        _context = context;
    }

    [HttpGet]
    public async Task<ActionResult<IEnumerable<ActivityCategoryResponseDto>>> GetCategories()
    {
        var categories = await _context.ActivityCategories
            .AsNoTracking()
            .OrderBy(c => c.CategoryId)
            .Select(c => new ActivityCategoryResponseDto
            {
                CategoryId = c.CategoryId,
                CategoryName = c.CategoryName,
                Description = c.Description
            })
            .ToListAsync();

        return Ok(categories);
    }

    [HttpGet("{id:int}")]
    public async Task<ActionResult<ActivityCategoryResponseDto>> GetCategory(int id)
    {
        var category = await _context.ActivityCategories
            .AsNoTracking()
            .Where(c => c.CategoryId == id)
            .Select(c => new ActivityCategoryResponseDto
            {
                CategoryId = c.CategoryId,
                CategoryName = c.CategoryName,
                Description = c.Description
            })
            .FirstOrDefaultAsync();

        if (category == null)
        {
            return NotFound(new { message = "Không tìm thấy danh mục hoạt động." });
        }

        return Ok(category);
    }

    [HttpPost]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<ActivityCategoryResponseDto>> CreateCategory(
        [FromBody] UpsertActivityCategoryDto dto)
    {
        var category = new ActivityCategory
        {
            CategoryName = dto.CategoryName.Trim(),
            Description = dto.Description?.Trim()
        };

        _context.ActivityCategories.Add(category);
        await _context.SaveChangesAsync();

        var response = new ActivityCategoryResponseDto
        {
            CategoryId = category.CategoryId,
            CategoryName = category.CategoryName,
            Description = category.Description
        };

        return CreatedAtAction(nameof(GetCategory), new { id = category.CategoryId }, response);
    }

    [HttpPut("{id:int}")]
    [Authorize(Roles = "Admin")]
    public async Task<ActionResult<ActivityCategoryResponseDto>> UpdateCategory(
        int id,
        [FromBody] UpsertActivityCategoryDto dto)
    {
        var category = await _context.ActivityCategories.FindAsync(id);
        if (category == null)
        {
            return NotFound(new { message = "Không tìm thấy danh mục hoạt động." });
        }

        category.CategoryName = dto.CategoryName.Trim();
        category.Description = dto.Description?.Trim();
        await _context.SaveChangesAsync();

        return Ok(new ActivityCategoryResponseDto
        {
            CategoryId = category.CategoryId,
            CategoryName = category.CategoryName,
            Description = category.Description
        });
    }

    [HttpDelete("{id:int}")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> DeleteCategory(int id)
    {
        var category = await _context.ActivityCategories.FindAsync(id);
        if (category == null)
        {
            return NotFound(new { message = "Không tìm thấy danh mục hoạt động." });
        }

        var hasActivities = await _context.Activities.AnyAsync(a => a.CategoryId == id);
        if (hasActivities)
        {
            return Conflict(new { message = "Không thể xóa danh mục đang có hoạt động." });
        }

        _context.ActivityCategories.Remove(category);
        await _context.SaveChangesAsync();

        return NoContent();
    }
}