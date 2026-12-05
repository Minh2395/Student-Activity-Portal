using System.ComponentModel.DataAnnotations;

namespace StudentActivityPortal.Api.Dtos.Activities;

public class ActivityCategoryResponseDto
{
    public int CategoryId { get; set; }
    public string CategoryName { get; set; } = null!;
    public string? Description { get; set; }
}

public class UpsertActivityCategoryDto
{
    [Required(ErrorMessage = "Tên danh mục là bắt buộc.")]
    [MaxLength(100)]
    public string CategoryName { get; set; } = null!;

    [MaxLength(255)]
    public string? Description { get; set; }
}
