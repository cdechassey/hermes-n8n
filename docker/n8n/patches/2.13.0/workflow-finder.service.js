"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key, r)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.WorkflowFinderService = void 0;
const db_1 = require("@n8n/db");
const di_1 = require("@n8n/di");
const permissions_1 = require("@n8n/permissions");
const typeorm_1 = require("@n8n/typeorm");
const role_service_1 = require("../services/role.service");
/** OpenClaw: si N8N_DEV_OPEN_WORKFLOW_ACCESS=true, ignore le filtre user/projet (dev local uniquement). */
const openWorkflowAccess = () => process.env.N8N_DEV_OPEN_WORKFLOW_ACCESS === "true";
let WorkflowFinderService = class WorkflowFinderService {
    constructor(sharedWorkflowRepository, folderRepository, roleService) {
        this.sharedWorkflowRepository = sharedWorkflowRepository;
        this.folderRepository = folderRepository;
        this.roleService = roleService;
    }
    async findWorkflowForUser(workflowId, user, scopes, options = {}) {
        if (openWorkflowAccess()) {
            const sharedWorkflow = await this.sharedWorkflowRepository.findWorkflowWithOptions(workflowId, {
                where: {},
                includeTags: options.includeTags,
                includeParentFolder: options.includeParentFolder,
                includeActiveVersion: options.includeActiveVersion,
                em: options.em,
            });
            if (sharedWorkflow) {
                return sharedWorkflow.workflow;
            }
            // OpenClaw dev : certains imports / états de BDD n’ont pas de ligne shared_workflow — éviter le faux « without permissions »
            const em = options.em ?? this.sharedWorkflowRepository.manager;
            const relations = {};
            if (options.includeTags) {
                relations.tags = true;
            }
            if (options.includeParentFolder) {
                relations.parentFolder = true;
            }
            if (options.includeActiveVersion) {
                relations.activeVersion = { workflowPublishHistory: true };
            }
            const findOpts = { where: { id: workflowId } };
            if (Object.keys(relations).length) {
                findOpts.relations = relations;
            }
            const wf = await em.findOne(db_1.WorkflowEntity, findOpts);
            return wf ?? null;
        }
        let where = {};
        if (!(0, permissions_1.hasGlobalScope)(user, scopes, { mode: 'allOf' })) {
            const [projectRoles, workflowRoles] = await Promise.all([
                this.roleService.rolesWithScope('project', scopes, options.em),
                this.roleService.rolesWithScope('workflow', scopes, options.em),
            ]);
            where = {
                role: (0, typeorm_1.In)(workflowRoles),
                project: {
                    projectRelations: {
                        role: (0, typeorm_1.In)(projectRoles),
                        userId: user.id,
                    },
                },
            };
        }
        const sharedWorkflow = await this.sharedWorkflowRepository.findWorkflowWithOptions(workflowId, {
            where,
            includeTags: options.includeTags,
            includeParentFolder: options.includeParentFolder,
            includeActiveVersion: options.includeActiveVersion,
            em: options.em,
        });
        if (!sharedWorkflow) {
            return null;
        }
        return sharedWorkflow.workflow;
    }
    async findAllWhere(user, scopes, folderId, projectId) {
        let where = {};
        if (folderId) {
            const subFolderIds = await this.folderRepository.getAllFolderIdsInHierarchy(folderId, projectId);
            where = {
                ...where,
                workflow: {
                    parentFolder: (0, typeorm_1.In)([folderId, ...subFolderIds]),
                },
            };
        }
        if (openWorkflowAccess()) {
            if (projectId) {
                where = {
                    ...where,
                    project: {
                        id: projectId,
                    },
                };
            }
            return where;
        }
        if (!(0, permissions_1.hasGlobalScope)(user, scopes, { mode: 'allOf' })) {
            const [projectRoles, workflowRoles] = await Promise.all([
                this.roleService.rolesWithScope('project', scopes),
                this.roleService.rolesWithScope('workflow', scopes),
            ]);
            where = {
                ...where,
                role: (0, typeorm_1.In)(workflowRoles),
                project: {
                    ...(projectId && { id: projectId }),
                    projectRelations: {
                        role: (0, typeorm_1.In)(projectRoles),
                        userId: user.id,
                    },
                },
            };
        }
        else if (projectId) {
            where = {
                ...where,
                project: {
                    id: projectId,
                },
            };
        }
        return where;
    }
    async findWorkflowIdsWithScopeForUser(workflowIds, user, scopes) {
        if (workflowIds.length === 0)
            return new Set();
        const where = await this.findAllWhere(user, scopes);
        const sharedWorkflows = await this.sharedWorkflowRepository.find({
            select: { workflowId: true },
            where: { ...where, workflowId: (0, typeorm_1.In)(workflowIds) },
        });
        return new Set(sharedWorkflows.map((sw) => sw.workflowId));
    }
    async findAllWorkflowIdsForUser(user, scopes, folderId, projectId) {
        const where = await this.findAllWhere(user, scopes, folderId, projectId);
        const sharedWorkflows = await this.sharedWorkflowRepository.find({
            select: { workflowId: true, projectId: true },
            where,
        });
        return sharedWorkflows.map(({ workflowId }) => workflowId);
    }
    async findAllWorkflowsForUser(user, scopes, folderId, projectId) {
        const where = await this.findAllWhere(user, scopes, folderId, projectId);
        const sharedWorkflows = await this.sharedWorkflowRepository.find({
            where,
            relations: {
                workflow: {
                    shared: { project: true },
                },
            },
        });
        return sharedWorkflows.map((sw) => ({ ...sw.workflow, projectId: sw.projectId }));
    }
};
exports.WorkflowFinderService = WorkflowFinderService;
exports.WorkflowFinderService = WorkflowFinderService = __decorate([
    (0, di_1.Service)(),
    __metadata("design:paramtypes", [db_1.SharedWorkflowRepository,
        db_1.FolderRepository,
        role_service_1.RoleService])
], WorkflowFinderService);
//# sourceMappingURL=workflow-finder.service.js.map
