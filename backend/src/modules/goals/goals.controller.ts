import { Controller, Get, Post, Put, Delete, Param, Body, UseGuards } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiBearerAuth } from '@nestjs/swagger';
import { GoalsService } from './goals.service';
import { JwtAuthGuard } from '../../common/guards/jwt-auth.guard';
import { Public } from '../../common/decorators/public.decorator';

@ApiTags('goals')
@ApiBearerAuth('access-token')
@UseGuards(JwtAuthGuard)
@Public()   // Goals are public for the demo — auth optional
@Controller()
export class GoalsController {
  constructor(private svc: GoalsService) {}

  @Get('user/:userId/goals')
  @ApiOperation({ summary: 'Get goals for user' })
  getGoals(@Param('userId') userId: string) {
    return this.svc.getGoals(userId);
  }

  @Post('user/:userId/goals')
  @ApiOperation({ summary: 'Create a goal' })
  createGoal(@Param('userId') userId: string, @Body() body: any) {
    return this.svc.createGoal(userId, body);
  }

  @Put('user/:userId/goals/:goalId')
  @ApiOperation({ summary: 'Update a goal' })
  updateGoal(
    @Param('userId') userId: string,
    @Param('goalId') goalId: string,
    @Body() body: any,
  ) {
    return this.svc.updateGoal(userId, goalId, body);
  }

  @Delete('user/:userId/goals/:goalId')
  @ApiOperation({ summary: 'Delete a goal' })
  deleteGoal(@Param('userId') userId: string, @Param('goalId') goalId: string) {
    return this.svc.deleteGoal(userId, goalId);
  }

  // Legacy: /api/goals/:userId
  @Get('goals/:userId')
  @ApiOperation({ summary: 'Get goals (legacy route)' })
  getGoalsLegacy(@Param('userId') userId: string) {
    return this.svc.getGoals(userId);
  }

  // Goal projection endpoint (mirrors wealth-engine /api/recommend/goal-projection)
  @Post('recommend/goal-projection')
  @ApiOperation({ summary: 'Project goal completion timeline' })
  projectGoal(@Body() body: any) {
    return this.svc.projectGoal(body);
  }
}
