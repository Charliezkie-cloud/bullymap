namespace backend.DTOs.Categories
{
  public class UpdateCategoryRequestDto
  {
    public string? Name { get; set; }
    public string? IconKey { get; set; }
    public int? SortOrder { get; set; }
    public bool? IsActive { get; set; }
  }
}
